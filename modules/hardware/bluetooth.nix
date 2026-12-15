# Bluetooth hardware support, Blueman manager/applet, and pairing state persistence.

{
  config,
  lib,
  ...
}:

let
  cfg = config.mySystem.hardware.bluetooth;
in
{
  options.mySystem.hardware.bluetooth = {
    enable = lib.mkEnableOption "Bluetooth and Blueman";
  };

  config = lib.mkIf cfg.enable {
    hardware.bluetooth.enable = true;
    hardware.bluetooth.powerOnBoot = true;
    services.blueman.enable = true;

    environment.persistence."/persist".directories = [
      "/var/lib/bluetooth"
    ];
  };
}
