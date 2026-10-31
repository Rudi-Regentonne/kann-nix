# Reusable LUKS2 + btrfs + tmpfs / Disko layout.
#
# <device> (e.g. /dev/nvme0n1)
# ├── p1  1G    vfat   /boot          unencrypted, systemd-boot
# └── p2  rest  LUKS2  <host>-crypt
#     ├── /nix       persistent store
#     ├── /persist   opt-in system state
#     ├── /home      your files
#     └── /snapshots
#
# / itself is a tmpfs. Anything not listed under
# environment.persistence."/persist" is gone after reboot.

{ config, lib, ... }:

let
  cfg = config.mySystem.disk;
in
{
  options.mySystem.disk = {
    enable = lib.mkEnableOption "standard tmpfs / + LUKS2 + btrfs Disko layout";

    device = lib.mkOption {
      type = lib.types.str;
      default = "/dev/nvme0n1";
      description = "Default block device path to partition and format.";
    };

    rootTmpfsSize = lib.mkOption {
      type = lib.types.str;
      default = "8G";
      description = "Maximum size of the / tmpfs filesystem.";
    };

    espSize = lib.mkOption {
      type = lib.types.str;
      default = "1G";
      description = "Size of the EFI System Partition (/boot).";
    };

    luksLabel = lib.mkOption {
      type = lib.types.str;
      default = "${lib.toUpper config.networking.hostName}ROOT";
      description = "GPT partition label for the LUKS partition (used by /dev/disk/by-partlabel/).";
    };

    luksName = lib.mkOption {
      type = lib.types.str;
      default = "${lib.toLower config.networking.hostName}-crypt";
      description = "Device-mapper name for the opened LUKS container.";
    };

    tpm2Unlock = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to pass tpm2-device=auto in crypttabExtraOpts.";
    };
  };

  config = lib.mkIf cfg.enable {
    disko.devices = {
      nodev."/" = {
        fsType = "tmpfs";
        mountOptions = [
          "size=${cfg.rootTmpfsSize}"
          "mode=755"
          "nosuid"
          "nodev"
        ];
      };

      disk.main = {
        type = "disk";
        device = cfg.device;
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              priority = 1;
              name = "ESP";
              size = cfg.espSize;
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [
                  "umask=0077"
                  "fmask=0077"
                  "dmask=0077"
                ];
              };
            };

            luks = {
              size = "100%";
              label = cfg.luksLabel;
              content = {
                type = "luks";
                name = cfg.luksName;
                # Asks for the passphrase twice during install. That passphrase
                # is the fallback when the TPM cannot unseal. Remember it.
                askPassword = true;
                extraFormatArgs = [
                  "--pbkdf"
                  "argon2id"
                  "--pbkdf-memory"
                  "1048576"
                  "--iter-time"
                  "10000"
                ];
                settings = {
                  allowDiscards = true;
                  crypttabExtraOpts = lib.optional cfg.tpm2Unlock "tpm2-device=auto";
                };
                content = {
                  type = "btrfs";
                  extraArgs = [ "-f" ];
                  subvolumes = {
                    "/nix" = {
                      mountpoint = "/nix";
                      mountOptions = [
                        "compress=zstd"
                        "noatime"
                      ];
                    };
                    "/persist" = {
                      mountpoint = "/persist";
                      mountOptions = [
                        "compress=zstd"
                        "noatime"
                      ];
                    };
                    "/home" = {
                      mountpoint = "/home";
                      mountOptions = [
                        "compress=zstd"
                        "noatime"
                      ];
                    };
                    "/snapshots" = {
                      mountpoint = "/snapshots";
                      mountOptions = [
                        "compress=zstd"
                        "noatime"
                      ];
                    };
                  };
                };
              };
            };
          };
        };
      };
    };
  };
}
