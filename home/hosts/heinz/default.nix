# Desktop ("Heinz") Home Manager host configuration.

{ ... }:

{
  myHome.hyprdynamicmonitors = {
    enable = true;
    hostDir = "/home/qajus/Frank/home/hosts/heinz";
    disablePowerEvents = true;
  };

  # Optimize local Rust builds on Heinz for Zen 5 (non-interactive SSH from cargo-remote ignores sessionVariables)
  home.sessionVariables.RUSTFLAGS = "-C target-cpu=znver5";
}
