# Frank

NixOS config for Frank (Framework 13, AMD Ryzen 5 7640U) and additional hosts. Hyprland with ReGreet (`greetd`) and a Plymouth boot splash.

```text
flake.nix                        inputs, mkHost, hosts, and installer ISO output
modules/
  common/                        shared config (users, boot, desktop, impermanence, nix, programs)
  hardware/                      per-host toggles (laptop, fingerprint, secure-boot)
  disko/btrfs-luks-tmpfs.nix     LUKS2 + btrfs + tmpfs / layout
hosts/
  frank/                         Framework 13 (AMD Ryzen 5 7640U) host and disk config
  heinz/                         Desktop PC (AMD Ryzen 7 9700X + RTX 3060) host and disk config
home/
  home.nix                       shared user environment (Hyprland, Waybar, lf, Firefox, direnv)
  modules/                       shared Home Manager modules (hyprdynamicmonitors.nix)
  hosts/                         per-host monitor profiles & HDM configs (frank/, heinz/)
  files/                         dotfiles and scripts
iso/
  default.nix                    minimal NixOS installer ISO with this repo bundled
  installer.sh                   TUI installer (selects host, disk, and age key / YubiKey)
install.sh                       wrapper around iso/installer.sh
.sops.yaml                       keys allowed to decrypt secrets/secrets.yaml
secrets/                         encrypted login hash. laptop-age.key is gitignored.
```

## What survives a reboot

`/` is a tmpfs. A file written into the system root is gone after reboot. That includes malware that is not on the keep-list. It does not include anything in `/home`.

| Path | After reboot |
|---|---|
| `/` | gone |
| `~/.cache` | gone |
| `/home` | kept |
| `/nix` | kept |
| `/persist` | kept (Wi-Fi, Bluetooth, fingerprints, ReGreet, Podman storage, fwupd, sbctl keys, machine id, sops age key) |

A browser extension, a shell rc, or anything else under `/home` survives. This is not an antivirus.

## Passwords and SOPS

With `/` wiped every boot, `passwd` does not stick. The login hash is in `secrets/secrets.yaml`. To change it:

```sh
HASH=$(nix shell nixpkgs#mkpasswd -c 'mkpasswd -m yescrypt')
sops set secrets/secrets.yaml '["qajus-password"]' "$HASH"
sudo nixos-rebuild switch --flake ~/Frank
```

`sops` uses `~/.config/sops/age/keys.txt` for editing. Activation decrypts with `/persist/sops/age/keys.txt` (root-only). Sudo asks for the login password or a fingerprint after you enroll one. There is no passwordless sudo.

## Install

### Option A: Custom Installer ISO

Build an ISO with this repo, `disko`, `gum`, `sops`, and YubiKey tools baked in:

```sh
nix build .#iso
```

The image is written to `./result/iso/`. Boot it in UEFI mode with Secure Boot disabled (or in Setup Mode), connect to Wi-Fi with `nmtui` if needed, and run:

```sh
sudo install-system
```

### Option B: Standard NixOS USB

Copy this repo onto the USB stick and run:

```sh
sudo ./install.sh
```

### What the installer does

1. Prompts for which host in `hosts/` to install.
2. Prompts for which disk to wipe and partition (updates `hosts/<host>/disk.nix` if you pick a different disk than the host default).
3. Prompts for the SOPS age key:
   - From a separate USB stick/partition (mounts it read-only and lets you pick the `.key` file),
   - From a YubiKey (`age-plugin-yubikey`), or
   - From a local file path.
4. Runs Disko (asks for the LUKS passphrase twice), installs `/persist/sops/age/keys.txt`, copies this repo to `/home/qajus/Frank`, runs `nixos-install`, and enrolls TPM2.

After reboot, log in via ReGreet and enroll a fingerprint with `fprintd-enroll` (run as `qajus`, not with `sudo`).

## Adding a Second System

1. Create `hosts/<name>/default.nix` and `hosts/<name>/disk.nix`:

```nix
# hosts/<name>/default.nix
{ inputs, ... }:
{
  imports = [ ./disk.nix ];

  networking.hostName = "<name>";

  mySystem.hardware = {
    laptop.enable = false;      # power-profiles, lid switch, bluetooth, fwupd
    fingerprint.enable = false; # fprintd + PAM
    secureBoot.enable = true;   # Lanzaboote
  };
}
```

```nix
# hosts/<name>/disk.nix
{ ... }:
{
  mySystem.disk = {
    enable = true;
    device = "/dev/nvme0n1";
  };
}
```

2. Add `<name> = mkHost { hostPath = ./hosts/<name>; homeModule = ./home/hosts/<name>; };` under `nixosConfigurations` in `flake.nix`.

## Rebuilding

`sys-switch` (or `sudo nixos-rebuild switch --flake ~/Frank`) automatically builds the configuration matching the machine's current `networking.hostName`.

## Secure Boot

`mySystem.hardware.secureBoot.enable = true` turns on Lanzaboote with `autoGenerateKeys` and `autoEnrollKeys`:

1. Keys in `/var/lib/sbctl` (persisted on `/persist/var/lib/sbctl`) are generated automatically during install or rebuild if missing.
2. Put the BIOS into Secure Boot **Setup Mode** (clear keys in BIOS). On the next boot, Lanzaboote enrolls the keys (including Microsoft keys so `fwupd` still works) and reboots with Secure Boot active.
3. Once Secure Boot is active, re-bind the TPM unlock token to the Secure Boot chain:

```sh
sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto /dev/disk/by-partlabel/<HOST>ROOT
```

*(For Frank, the partition label is `FRANKROOT`.)*
