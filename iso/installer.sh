#!/usr/bin/env bash
# Interactive TUI installer for multi-host NixOS configurations.
# Supports selecting the target host, target disk, and loading the SOPS age key
# from a separate USB drive or YubiKey (age-plugin-yubikey).

set -euo pipefail

export NIX_CONFIG="extra-experimental-features = nix-command flakes${NIX_CONFIG:+$'\n'$NIX_CONFIG}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -d "/etc/nixos-config/hosts" ]]; then
  DEFAULT_SOURCE_DIR="/etc/nixos-config"
elif [[ -d "${SCRIPT_DIR}/hosts" ]]; then
  DEFAULT_SOURCE_DIR="${SCRIPT_DIR}"
else
  DEFAULT_SOURCE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
fi

WORK_DIR="/tmp/nixos-install-config"
KEY_STAGING="/tmp/installer-age.key"
USB_MNT="/tmp/installer-key-usb"

red()   { printf '\033[31m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }
info()  { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn()  { printf '\033[33mWARN:\033[0m %s\n' "$*"; }

cleanup() {
  if mountpoint -q "${USB_MNT}" 2>/dev/null; then
    umount "${USB_MNT}" 2>/dev/null || true
  fi
  if mountpoint -q /mnt/var/lib/sbctl 2>/dev/null; then
    umount /mnt/var/lib/sbctl 2>/dev/null || true
  fi
  rm -f "${KEY_STAGING}"
}
trap cleanup EXIT

has_gum() {
  command -v gum >/dev/null 2>&1
}

banner() {
  if has_gum; then
    gum style \
      --border double \
      --margin "1 0" \
      --padding "1 3" \
      --border-foreground 212 \
      "NixOS Multi-Host System Installer" \
      "Impermanence (tmpfs /) + Disko (LUKS2 + Btrfs) + SOPS"
  else
    echo "============================================================"
    echo "  NixOS Multi-Host System Installer"
    echo "  Impermanence (tmpfs /) + Disko (LUKS2 + Btrfs) + SOPS"
    echo "============================================================"
  fi
}

choose_one() {
  local header="$1"
  shift
  if has_gum; then
    gum choose --header "${header}" "$@"
  else
    echo "${header}" >&2
    local PS3="Select number: "
    local opt
    select opt in "$@"; do
      if [[ -n "${opt:-}" ]]; then
        printf '%s\n' "${opt}"
        return 0
      fi
    done
  fi
}

prompt_input() {
  local prompt="$1"
  local default="${2:-}"
  if has_gum; then
    gum input --prompt "${prompt} " --value "${default}"
  else
    local ans
    read -r -p "${prompt} [${default}]: " ans
    printf '%s\n' "${ans:-$default}"
  fi
}

confirm_yes_no() {
  local prompt="$1"
  if has_gum; then
    gum confirm "${prompt}"
  else
    local ans
    read -r -p "${prompt} [y/N]: " ans
    [[ "${ans}" == "y" || "${ans}" == "Y" ]]
  fi
}

# ------------------------------------------------------------------- 1. Pre-flight
if [[ "$(id -u)" -ne 0 ]]; then
  red "ERROR: run the installer as root (e.g. sudo install-system or sudo ./install.sh)"
  exit 1
fi

if [[ ! -d /sys/firmware/efi ]]; then
  red "ERROR: system is not booted in UEFI mode. systemd-boot/Lanzaboote requires UEFI."
  exit 1
fi

mkdir -p /etc/nix
if ! grep -qs 'nix-command flakes' /etc/nix/nix.conf 2>/dev/null; then
  printf '\nextra-experimental-features = nix-command flakes\n' >> /etc/nix/nix.conf
fi

banner

# ------------------------------------------------------------------- 2. Config Source
info "Preparing configuration workspace..."
rm -rf "${WORK_DIR}"
mkdir -p "${WORK_DIR}"
cp -a "${DEFAULT_SOURCE_DIR}/." "${WORK_DIR}/"
chmod -R u+w "${WORK_DIR}"

if [[ ! -s "${WORK_DIR}/secrets/secrets.yaml" ]]; then
  red "ERROR: secrets/secrets.yaml is missing or empty in ${WORK_DIR}."
  exit 1
fi

# ------------------------------------------------------------------- 3. Choose Host
mapfile -t HOSTS < <(find "${WORK_DIR}/hosts" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort)
if [[ "${#HOSTS[@]}" -eq 0 ]]; then
  red "ERROR: No host directories found in ${WORK_DIR}/hosts/"
  exit 1
fi

if [[ -n "${HOST:-}" ]]; then
  SELECTED_HOST="${HOST}"
else
  SELECTED_HOST="$(choose_one "Select target device configuration to install:" "${HOSTS[@]}")"
fi

info "Selected host: ${SELECTED_HOST}"

DEFAULT_DISK="$(nix eval --raw "${WORK_DIR}#nixosConfigurations.${SELECTED_HOST}.config.mySystem.disk.device" 2>/dev/null || echo "/dev/nvme0n1")"
LUKS_LABEL="$(nix eval --raw "${WORK_DIR}#nixosConfigurations.${SELECTED_HOST}.config.mySystem.disk.luksLabel" 2>/dev/null || echo "${SELECTED_HOST^^}ROOT")"

# ------------------------------------------------------------------- 4. Choose Disk
if [[ -n "${DISK:-}" ]]; then
  SELECTED_DISK="${DISK}"
else
  mapfile -t DISK_LINES < <(
    lsblk -J -d -p -o NAME,SIZE,MODEL,TRAN,TYPE | jq -r '
      .blockdevices[]
      | select(.type == "disk")
      | select(.name | test("^/dev/(loop|zram|sr|fd)") | not)
      | "\(.name)  (\(.size // "-"), \(.model // "disk") \(.tran // ""))"
    '
  )

  if [[ "${#DISK_LINES[@]}" -eq 0 ]]; then
    red "ERROR: No suitable target disks detected via lsblk."
    exit 1
  fi

  DISK_CHOICE="$(choose_one "Select target disk to wipe and install onto (host default: ${DEFAULT_DISK}):" "${DISK_LINES[@]}")"
  SELECTED_DISK="$(awk '{print $1}' <<<"${DISK_CHOICE}")"
fi

if [[ ! -b "${SELECTED_DISK}" ]]; then
  red "ERROR: ${SELECTED_DISK} is not a valid block device."
  exit 1
fi

info "Selected target disk: ${SELECTED_DISK}"

if [[ "${SELECTED_DISK}" != "${DEFAULT_DISK}" ]]; then
  info "Updating ${SELECTED_HOST} disk device from ${DEFAULT_DISK} to ${SELECTED_DISK}..."
  if [[ -f "${WORK_DIR}/hosts/${SELECTED_HOST}/disk.nix" ]]; then
    sed -i "s|device = \"${DEFAULT_DISK}\";|device = \"${SELECTED_DISK}\";|g" "${WORK_DIR}/hosts/${SELECTED_HOST}/disk.nix"
  fi
fi

# ------------------------------------------------------------------- 5. SOPS Age Key / YubiKey
acquire_age_key() {
  if [[ -n "${SOPS_LAPTOP_KEY:-}" && -s "${SOPS_LAPTOP_KEY}" ]]; then
    cp "${SOPS_LAPTOP_KEY}" "${KEY_STAGING}"
    chmod 600 "${KEY_STAGING}"
    KEY_SOURCE_DESC="Env path (${SOPS_LAPTOP_KEY})"
    return 0
  fi

  local options=()
  if [[ -s "${DEFAULT_SOURCE_DIR}/secrets/laptop-age.key" ]]; then
    options+=("Use bundled secrets/laptop-age.key")
  fi
  options+=(
    "Load age key from a separate USB drive / partition"
    "Use a YubiKey (age-plugin-yubikey)"
    "Enter custom file path to age key"
  )

  local method
  method="$(choose_one "How should the SOPS age key (/persist/sops/age/keys.txt) be provisioned?" "${options[@]}")"

  case "${method}" in
    "Use bundled secrets/laptop-age.key")
      cp "${DEFAULT_SOURCE_DIR}/secrets/laptop-age.key" "${KEY_STAGING}"
      chmod 600 "${KEY_STAGING}"
      KEY_SOURCE_DESC="Bundled secrets/laptop-age.key"
      ;;

    "Load age key from a separate USB drive / partition")
      mapfile -t PART_LINES < <(
        lsblk -J -p -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT,TYPE | jq -r --arg disk "${SELECTED_DISK}" '
          .. | objects
          | select(.type? == "part")
          | select((.name // "") | startswith($disk) | not)
          | "\(.name)  [size=\(.size // "-") fs=\(.fstype // "-") label=\(.label // "-") mnt=\(.mountpoint // "unmounted")]"
        '
      )
      if [[ "${#PART_LINES[@]}" -eq 0 ]]; then
        red "No external partitions found. Plug in the USB stick with your age key and try again."
        return 1
      fi

      local part_choice part_dev existing_mnt search_root
      part_choice="$(choose_one "Select the USB partition containing your age key:" "${PART_LINES[@]}")"
      part_dev="$(awk '{print $1}' <<<"${part_choice}")"
      existing_mnt="$(lsblk -J -p -o NAME,MOUNTPOINT "${part_dev}" | jq -r '.blockdevices[0].mountpoint // empty')"

      if [[ -n "${existing_mnt}" ]]; then
        search_root="${existing_mnt}"
      else
        mkdir -p "${USB_MNT}"
        mount -o ro "${part_dev}" "${USB_MNT}"
        search_root="${USB_MNT}"
      fi

      mapfile -t KEY_FILES < <(find "${search_root}" -maxdepth 4 \( -name "*.key" -o -name "keys.txt" \) 2>/dev/null | sort)
      local chosen_key
      if [[ "${#KEY_FILES[@]}" -gt 0 ]]; then
        chosen_key="$(choose_one "Select the age key file on ${part_dev}:" "${KEY_FILES[@]}" "Enter path manually")"
        if [[ "${chosen_key}" == "Enter path manually" ]]; then
          chosen_key="$(prompt_input "Path inside ${search_root}:" "${search_root}/laptop-age.key")"
        fi
      else
        chosen_key="$(prompt_input "No *.key or keys.txt found automatically. Enter full path:" "${search_root}/laptop-age.key")"
      fi

      if [[ ! -s "${chosen_key}" ]]; then
        red "Selected file '${chosen_key}' does not exist or is empty."
        return 1
      fi

      cp "${chosen_key}" "${KEY_STAGING}"
      chmod 600 "${KEY_STAGING}"
      if mountpoint -q "${USB_MNT}" 2>/dev/null; then
        umount "${USB_MNT}"
      fi
      KEY_SOURCE_DESC="USB (${part_dev}: $(basename "${chosen_key}"))"
      ;;

    "Use a YubiKey (age-plugin-yubikey)")
      if ! command -v age-plugin-yubikey >/dev/null 2>&1; then
        red "age-plugin-yubikey is not installed in this environment."
        return 1
      fi
      info "Reading age identity from connected YubiKey..."
      local yubi_stub="/tmp/yubi-identity-stub.txt"
      if ! age-plugin-yubikey --identity > "${yubi_stub}" || [[ ! -s "${yubi_stub}" ]]; then
        rm -f "${yubi_stub}"
        red "No age identity found on YubiKey. Make sure it is plugged in and set up with age-plugin-yubikey."
        return 1
      fi

      # If secrets.yaml stores a host age key (e.g. laptop-age-key) encrypted for the YubiKey,
      # extract it so boots remain unattended without needing the YubiKey plugged in at every boot.
      if SOPS_AGE_KEY_FILE="${yubi_stub}" sops -d --extract '["laptop-age-key"]' "${WORK_DIR}/secrets/secrets.yaml" > "${KEY_STAGING}" 2>/dev/null && [[ -s "${KEY_STAGING}" ]]; then
        info "Extracted persistent age key from secrets.yaml via YubiKey (touch/PIN)."
        KEY_SOURCE_DESC="YubiKey -> extracted laptop-age-key from secrets.yaml"
      else
        cp "${yubi_stub}" "${KEY_STAGING}"
        KEY_SOURCE_DESC="YubiKey (age-plugin-yubikey identity)"
      fi
      rm -f "${yubi_stub}"
      chmod 600 "${KEY_STAGING}"
      ;;

    "Enter custom file path to age key")
      local manual_path
      manual_path="$(prompt_input "Enter path to age key file:" "/run/media/nixos/USB/laptop-age.key")"
      if [[ ! -s "${manual_path}" ]]; then
        red "File '${manual_path}' does not exist or is empty."
        return 1
      fi
      cp "${manual_path}" "${KEY_STAGING}"
      chmod 600 "${KEY_STAGING}"
      KEY_SOURCE_DESC="File (${manual_path})"
      ;;
  esac
}

until acquire_age_key; do
  warn "Failed to load age key. Please try again."
done

# ------------------------------------------------------------------- 6. Confirmation
TPM_STATUS="Not detected"
if [[ -e /dev/tpm0 || -e /dev/tpmrm0 ]]; then
  TPM_STATUS="Detected (will offer TPM2 auto-unlock enrollment)"
fi

echo
red "####################################################################"
red "#  DESTRUCTIVE INSTALLATION SUMMARY"
red "#  Host Config : ${SELECTED_HOST}"
red "#  Target Disk : ${SELECTED_DISK} (WILL BE COMPLETELY ERASED)"
red "#  LUKS Label  : ${LUKS_LABEL}"
red "#  Age Key     : ${KEY_SOURCE_DESC}"
red "#  TPM2        : ${TPM_STATUS}"
red "####################################################################"
echo

CONFIRM_DISK="$(prompt_input "Type the exact disk path (${SELECTED_DISK}) to confirm erasing it:" "")"
if [[ "${CONFIRM_DISK}" != "${SELECTED_DISK}" ]]; then
  red "Confirmation did not match '${SELECTED_DISK}'. Aborted."
  exit 1
fi

# ------------------------------------------------------------------- 7. Install Execution
cd "${WORK_DIR}"

info "Checking that the NixOS configuration for '${SELECTED_HOST}' evaluates..."
nix eval ".#nixosConfigurations.${SELECTED_HOST}.config.system.build.toplevel.drvPath" >/dev/null

info "Partitioning, formatting, and mounting ${SELECTED_DISK} via Disko..."
info "Disko will ask for the LUKS passphrase twice. Remember it!"
if command -v disko >/dev/null 2>&1; then
  disko --mode destroy,format,mount --flake "${WORK_DIR}#${SELECTED_HOST}"
else
  nix run github:nix-community/disko -- --mode destroy,format,mount --flake "${WORK_DIR}#${SELECTED_HOST}"
fi

info "Installing SOPS age key onto /mnt/persist/sops/age/keys.txt..."
install -d -m 755 /mnt/persist/sops/age
install -m 600 -o root -g root "${KEY_STAGING}" /mnt/persist/sops/age/keys.txt

# Bind-mount /mnt/persist/var/lib/sbctl to /mnt/var/lib/sbctl during install so
# Lanzaboote's autoGenerateKeys writes Secure Boot keys to persistent storage
# rather than the /mnt tmpfs.
install -d -m 700 /mnt/persist/var/lib/sbctl
install -d -m 700 /mnt/var/lib/sbctl
mount --bind /mnt/persist/var/lib/sbctl /mnt/var/lib/sbctl

info "Copying repository into /mnt/home/qajus/Frank..."
install -d -m 755 -o 1000 -g 100 /mnt/home/qajus/Frank
cp -a "${WORK_DIR}/." /mnt/home/qajus/Frank/
rm -f /mnt/home/qajus/Frank/secrets/laptop-age.key
chown -R 1000:100 /mnt/home/qajus/Frank

info "Installing NixOS for host '${SELECTED_HOST}'..."
nixos-install --flake "${WORK_DIR}#${SELECTED_HOST}" --no-root-passwd

umount /mnt/var/lib/sbctl 2>/dev/null || true

LUKS_PART="/dev/disk/by-partlabel/${LUKS_LABEL}"
if [[ ! -e "${LUKS_PART}" ]]; then
  udevadm settle || true
  if [[ "${SELECTED_DISK}" =~ [0-9]$ ]]; then
    LUKS_PART="${SELECTED_DISK}p2"
  else
    LUKS_PART="${SELECTED_DISK}2"
  fi
fi

if [[ -e /dev/tpm0 || -e /dev/tpmrm0 ]]; then
  if confirm_yes_no "Enroll LUKS partition (${LUKS_PART}) into TPM2 now?"; then
    info "Enrolling the disk key into the TPM..."
    info "Enter the LUKS passphrase when asked."
    if ! systemd-cryptenroll --tpm2-device=auto "${LUKS_PART}"; then
      red "TPM enrollment failed. The system is installed."
      red "You will be asked for the LUKS passphrase at boot until you run:"
      red "  sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto /dev/disk/by-partlabel/${LUKS_LABEL}"
    else
      green "TPM enrollment OK. Boot should not ask for the disk passphrase."
    fi
  fi
fi

cat <<EOF

Installed host '${SELECTED_HOST}' onto ${SELECTED_DISK}. Next:

  1. umount -R /mnt   (if anything is still mounted)
  2. reboot
  3. Put BIOS Secure Boot into "Setup Mode" to let Lanzaboote auto-enroll keys.
  4. Log in as qajus in ReGreet.
  5. If the machine has a fingerprint reader: fprintd-enroll

EOF

green "Installation complete!"
