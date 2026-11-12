# Framework 13 ("Frank") Home Manager host configuration.

{ lib, ... }:

let
  vpn = ''
    vpn() {
      case "$1" in
        up) sudo systemctl start wg-quick-frank ;;
        down) sudo systemctl stop wg-quick-frank ;;
        *) echo "usage: vpn up|down" >&2; return 1 ;;
      esac
    }
  '';
in
{
  myHome.hyprdynamicmonitors = {
    enable = true;
    hostDir = "/home/qajus/Frank/home/hosts/frank";
    disablePowerEvents = false;
  };

  programs.zsh.initContent = lib.mkAfter vpn;
  programs.bash.initExtra = lib.mkAfter vpn;
}
