# Shared system configuration across all machines.

{ lib, ... }:

{
  imports = [
    ./boot.nix
    ./desktop.nix
    ./impermanence.nix
    ./nix.nix
    ./programs.nix
    ./users.nix
  ];

  time.timeZone = lib.mkDefault "Europe/Berlin";
  i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_TIME = "de_DE.UTF-8";
    LC_NUMERIC = "de_DE.UTF-8";
    LC_MONETARY = "de_DE.UTF-8";
    LC_PAPER = "de_DE.UTF-8";
    LC_MEASUREMENT = "de_DE.UTF-8";
  };

  networking.networkmanager.enable = true;
  networking.firewall = {
    enable = true;
    # Miracast (gnome-network-displays) creates a p2p-wl* Wi-Fi Direct interface.
    trustedInterfaces = [ "p2p-wl+" ];
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
    publish = {
      enable = true;
      userServices = true;
    };
  };

  services.karsten = {
    enable = true;
    receiver.enable = false;
  };

  security.tpm2.enable = lib.mkDefault true;

  services.gvfs.enable = true;
  hardware.logitech.wireless.enable = true;
  programs.solaar.enable = true;

  zramSwap.enable = true;
  zramSwap.memoryPercent = lib.mkDefault 12;

  system.stateVersion = lib.mkDefault "25.11";
}
