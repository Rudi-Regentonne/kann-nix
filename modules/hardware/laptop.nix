# Laptop-specific hardware, power management, and lid handling.

{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.mySystem.hardware.laptop;
in
{
  options.mySystem.hardware.laptop = {
    enable = lib.mkEnableOption "laptop power management, fwupd, and lid switch rules";
  };

  config = lib.mkIf cfg.enable {
    services.upower.enable = true;
    services.power-profiles-daemon.enable = true;
    # The daemon starts in balanced, and its state file is on the tmpfs root.
    # Set the profile after the daemon is up. A manual change lasts until reboot.
    systemd.services.default-power-saver = {
      description = "Set the power profile to power-saver";
      wantedBy = [ "power-profiles-daemon.service" ];
      after = [ "power-profiles-daemon.service" ];
      requires = [ "power-profiles-daemon.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${pkgs.power-profiles-daemon}/bin/powerprofilesctl set power-saver";
      };
    };

    services.fwupd.enable = true;

    services.logind.settings = {
      Login = {
        HandlePowerKey = "suspend";
        HandlePowerKeyLongPress = "ignore";
        HandleLidSwitch = "suspend";
        HandleLidSwitchExternalPower = "suspend";
        HandleLidSwitchDocked = "ignore";
        HoldoffTimeoutSec = "5s";
      };
    };

    environment.persistence."/persist".directories = [
      "/var/lib/fwupd"
    ];
  };
}
