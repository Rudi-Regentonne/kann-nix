# Custom minimal NixOS Installer ISO configuration.
#
# Build with:
#   nix build .#iso
#
# The resulting ISO is at ./result/iso/*.iso.
# Boot it on any target machine and run:
#   sudo install-system

{
  inputs,
  pkgs,
  lib,
  modulesPath,
  ...
}:

let
  installSystemPkg = pkgs.writeShellApplication {
    name = "install-system";
    runtimeInputs = [
      inputs.disko.packages.${pkgs.stdenv.hostPlatform.system}.disko
    ]
    ++ (with pkgs; [
      age
      age-plugin-yubikey
      coreutils
      cryptsetup
      findutils
      fzf
      gawk
      git
      gnugrep
      gnused
      gum
      jq
      nix
      nixos-install-tools
      parted
      sops
      systemd
      util-linux
      yubikey-manager
    ]);
    text = builtins.readFile ./installer.sh;
  };
in
{
  imports = [
    (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix")
  ];

  networking.hostName = "nixos-installer";
  networking.networkmanager.enable = true;
  # installation-cd-minimal enables wireless (wpa_supplicant) by default, which
  # conflicts with NetworkManager unless disabled.
  networking.wireless.enable = lib.mkForce false;

  services.xserver.xkb.layout = "de";
  services.xserver.xkb.variant = "neo_qwertz";
  console.useXkbConfig = true;

  # Enable smartcard daemon & udev rules so YubiKeys work out of the box.
  services.pcscd.enable = true;
  services.udev.packages = with pkgs; [
    yubikey-personalization
  ];

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    substituters = [
      "https://cache.nixos.org"
      "https://nix-community.cachix.org"
      "https://devenv.cachix.org"
    ];
    trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
    ];
  };

  # Bundle a clean snapshot of this flake repository at /etc/nixos-config.
  environment.etc."nixos-config".source = inputs.self;

  environment.systemPackages = [
    installSystemPkg
    inputs.disko.packages.${pkgs.stdenv.hostPlatform.system}.disko
  ]
  ++ (with pkgs; [
    age
    age-plugin-yubikey
    cryptsetup
    fzf
    git
    gum
    jq
    neovim
    parted
    sbctl
    sops
    yubikey-manager
  ]);

  services.getty.helpLine = ''

    ======================================================================
      NixOS Multi-Host Installer ISO
      - Connect to Wi-Fi (if needed):  nmtui
      - Launch TUI system installer:   sudo install-system
    ======================================================================
  '';
}
