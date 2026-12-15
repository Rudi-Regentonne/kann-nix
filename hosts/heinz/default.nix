# Host configuration for "Heinz" (Desktop PC: AMD Ryzen 7 9700X + NVIDIA RTX 3060).

{ config, ... }:

{
  imports = [
    ./disk.nix
  ];

  networking.hostName = "Heinz";

  mySystem.hardware = {
    bluetooth.enable = true;
    laptop.enable = false;
    fingerprint.enable = false;
    secureBoot.enable = true;
    spacemouse.enable = true;
    bob3.enable = false;
  };

  # ---------------------------------------------------------------- CPU (AMD 9700X)
  hardware.cpu.amd.updateMicrocode = true;
  boot.kernelModules = [ "kvm-amd" ];

  # ---------------------------------------------------------------- GPU (NVIDIA RTX 3060)
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = false;
    powerManagement.finegrained = false;
    open = true;
    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  # ---------------------------------------------------------------- Wake-on-LAN
  # Enable Magic Packet Wake-on-LAN across any wired Ethernet interface via systemd-udevd (.link).
  systemd.network.links."10-ethernet-wol" = {
    matchConfig.Type = "ether";
    linkConfig.WakeOnLan = "magic";
  };

  # ---------------------------------------------------------------- SSH Server
  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  users.users.qajus.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIK9XpFuOrdxXr5X2xxLDfcrvw6dKPM1fdjfnpkxrP4iU qajus@Frank"
  ];
}
