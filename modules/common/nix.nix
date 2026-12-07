# Nix daemon settings, binary caches, and garbage collection.

{ ... }:

{
  nixpkgs.config = {
    allowUnfree = true;
    # Zotero's runtime in nixpkgs-unstable is still built against ESR 140
    # until upstream Zotero rebases onto the next ESR.
    permittedInsecurePackages = [
      "firefox-esr-140-bin-unwrapped-140.17.0esr"
    ];
  };

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
    # HTTP/2 to Fastly (cache.nixos.org) often stalls at tens of kbit/s
    # even when IPv4 curl over HTTP/1.1 is fine.
    http2 = false;
    connect-timeout = 5;
    stalled-download-timeout = 20;
    trusted-users = [
      "root"
      "qajus"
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

  programs.nh = {
    enable = true;
    flake = "/home/qajus/Frank";
    clean = {
      enable = true;
      extraArgs = "--keep-since 14d --keep 5";
    };
  };
}
