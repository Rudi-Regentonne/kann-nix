# 3Dconnexion SpaceMouse support (spacenavd daemon + hidraw udev access).

{ config, lib, ... }:

let
  cfg = config.mySystem.hardware.spacemouse;
in
{
  options.mySystem.hardware.spacemouse = {
    enable = lib.mkEnableOption "3Dconnexion SpaceMouse support (spacenavd + hidraw udev rule)";
  };

  config = lib.mkIf cfg.enable {
    hardware.spacenavd.enable = true;
    services.udev.extraRules = ''
      SUBSYSTEM=="hidraw", ATTRS{idVendor}=="256f", MODE="0660", TAG+="uaccess"
    '';
  };
}
