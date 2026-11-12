# Secure Boot via Lanzaboote.
#
# Keys live in /var/lib/sbctl (persisted at /persist/var/lib/sbctl).
# With autoGenerateKeys and autoEnrollKeys enabled:
# - Missing keys are generated automatically during install/rebuild.
# - Putting the BIOS Secure Boot into "Setup Mode" will automatically enroll
#   the keys (including Microsoft keys for fwupd) on the next boot and reboot.

{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.mySystem.hardware.secureBoot;
in
{
  options.mySystem.hardware.secureBoot = {
    enable = lib.mkEnableOption "Secure Boot bootloader signing via Lanzaboote";
    pkiBundle = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/sbctl";
      description = "Path to the sbctl PKI bundle directory.";
    };
  };

  config = {
    environment.systemPackages = [ pkgs.sbctl ];

    environment.persistence."/persist".directories = [
      cfg.pkiBundle
    ];

    boot.lanzaboote = {
      enable = cfg.enable;
      pkiBundle = cfg.pkiBundle;
      autoGenerateKeys.enable = true;
      autoEnrollKeys = {
        enable = true;
        autoReboot = true;
      };
    };

    # Lanzaboote replaces systemd-boot when enabled.
    boot.loader.systemd-boot.enable = lib.mkIf cfg.enable (lib.mkForce false);
  };
}
