# Host configuration for "Frank" (Framework 13, AMD Ryzen 5 7640U).

{ inputs, config, pkgs, ... }:

{
  imports = [
    inputs.nixos-hardware.nixosModules.framework-13-7040-amd
    ../../modules/network/fritz-vpn.nix
    ../../modules/network/dhbw-vpn.nix
    ./disk.nix
  ];

  networking.hostName = "Frank";

  sops.secrets.shrek-public-ip = { };
  sops.secrets.frank-wg-private-key = {
    mode = "0400";
    owner = "root";
  };
  sops.templates."wg-quick-frank.conf".content = ''
    [Interface]
    Address = 10.10.10.11/32, fd10:10:10::11/128
    DNS = 10.10.10.1, 192.168.10.1
    PostUp = ${pkgs.wireguard-tools}/bin/wg set %i private-key ${config.sops.secrets.frank-wg-private-key.path}
    MTU = 1280

    [Peer]
    PublicKey = ADH2MRs6M1iwPcdmQmr4RB78D7/DDQ1+5nRlYs+EUlw=
    Endpoint = ${config.sops.placeholder.shrek-public-ip}:1194
    AllowedIPs = 0.0.0.0/0, ::/0
    PersistentKeepalive = 25
  '';
  networking.wg-quick.interfaces.frank = {
    autostart = false;
    configFile = config.sops.templates."wg-quick-frank.conf".path;
  };

  services.fritz-vpn.enable = true;
  services.dhbw-vpn.enable = true;

  mySystem.hardware = {
    bluetooth.enable = true;
    laptop.enable = true;
    fingerprint.enable = true;
    secureBoot.enable = true;
    spacemouse.enable = true;
    bob3.enable = true;
    ch343.enable = true;
    proAudio.enable = true;
  };

  # Kernel 6.18.57+ autoloads tiny_power_button alongside button on PNP0C0C:00.
  # tiny_power_button sends SIGRTMIN+4 (poweroff) straight to PID 1 on any press,
  # overriding logind's HandlePowerKey = "suspend" (nixpkgs#577729).
  boot.blacklistedKernelModules = [ "tiny_power_button" ];

  hardware.cpu.amd.updateMicrocode = true;

  # ~8 GB on 64 GB RAM. Keeps kernel memory management healthy without wasting space.
  zramSwap.memoryPercent = 12;
}
