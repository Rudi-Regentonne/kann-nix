# Hardware feature modules (toggleable per host).

{ ... }:

{
  imports = [
    ./bluetooth.nix
    ./laptop.nix
    ./fingerprint.nix
    ./secure-boot.nix
    ./spacemouse.nix
    ./bob3.nix
    ./ch343.nix
    ./pro-audio.nix
  ];
}
