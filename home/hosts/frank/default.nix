# Framework 13 ("Frank") Home Manager host configuration.

{ lib, pkgs, cargo-anywhere, ... }:

let

  vpn = ''
    vpn() {
      local svc
      _vpn_stop_others() {
        local keep="$1"
        for svc in wg-quick-frank fritz-vpn dhbw-vpn; do
          if [[ "$svc" != "$keep" ]] && systemctl is-active --quiet "$svc"; then
            sudo systemctl stop "$svc"
          fi
        done
      }

      case "''${1:-}" in
        up)
          case "''${2:-}" in
            ""|frank|wg)
              _vpn_stop_others wg-quick-frank
              sudo systemctl start wg-quick-frank
              ;;
            fritz)
              _vpn_stop_others fritz-vpn
              sudo systemctl start fritz-vpn
              ;;
            dhbw)
              _vpn_stop_others dhbw-vpn
              sudo systemctl start dhbw-vpn
              ;;
            *)
              echo "usage: vpn up [frank|fritz|dhbw]" >&2
              return 1
              ;;
          esac
          ;;
        fritz)
          _vpn_stop_others fritz-vpn
          sudo systemctl start fritz-vpn
          ;;
        dhbw)
          _vpn_stop_others dhbw-vpn
          sudo systemctl start dhbw-vpn
          ;;
        down)
          case "''${2:-}" in
            "")
              for svc in wg-quick-frank fritz-vpn dhbw-vpn; do
                if systemctl is-active --quiet "$svc"; then
                  sudo systemctl stop "$svc"
                fi
              done
              ;;
            frank|wg) sudo systemctl stop wg-quick-frank ;;
            fritz) sudo systemctl stop fritz-vpn ;;
            dhbw) sudo systemctl stop dhbw-vpn ;;
            *)
              echo "usage: vpn down [frank|fritz|dhbw]" >&2
              return 1
              ;;
          esac
          ;;
        status)
          local active=()
          systemctl is-active --quiet wg-quick-frank && active+=("frank (wg-quick-frank)")
          systemctl is-active --quiet fritz-vpn && active+=("fritz (fritz-vpn)")
          systemctl is-active --quiet dhbw-vpn && active+=("dhbw (dhbw-vpn)")
          if (( ''${#active[@]} == 0 )); then
            echo "disconnected"
          else
            printf '%s\n' "''${active[@]}"
          fi
          ;;
        *)
          echo "usage: vpn {up|down|status} [frank|fritz|dhbw]" >&2
          return 1
          ;;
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

  home.packages = [ cargo-anywhere.packages.${pkgs.stdenv.hostPlatform.system}.default ];

  programs.zsh.shellAliases.cr = "cargo anywhere";

  xdg.configFile."cargo-anywhere/config.toml".text = ''
    host = "heinz"
    env = "auto"
    target_cpu = "auto"
  '';

  programs.zsh.initContent = lib.mkAfter vpn;
  programs.bash.initExtra = lib.mkAfter vpn;
}
