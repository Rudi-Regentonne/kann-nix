# BOB3 / ProgBob USB-ISP programmer support.

{ config, lib, ... }:

let
  cfg = config.mySystem.hardware.bob3;
in
{
  options.mySystem.hardware.bob3 = {
    enable = lib.mkEnableOption "BOB3 / ProgBob USB-ISP programmer support (udev rules)";
  };

  config = lib.mkIf cfg.enable {
    services.udev.extraRules = ''
      # ProgBob USB-ISP Programmer
      SUBSYSTEM=="usb", ATTR{idVendor}=="16c0", ATTR{idProduct}=="05dc", MODE="0666", GROUP="dialout"
      SUBSYSTEMS=="usb", ATTRS{idVendor}=="16c0", ATTRS{idProduct}=="05dc", GROUP="dialout", MODE="0666"
    '';
  };
}
