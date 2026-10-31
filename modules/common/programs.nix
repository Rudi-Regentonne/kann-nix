# System-level programs, containers, and base packages.

{ pkgs, ... }:

{
  programs.zsh.enable = true;
  programs.steam.enable = true;

  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  environment.systemPackages = with pkgs; [
    hyprpolkitagent
    networkmanagerapplet
    pavucontrol
    age
    git
    sops
  ];
}
