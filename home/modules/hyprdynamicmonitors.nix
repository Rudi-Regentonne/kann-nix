# Reusable Home Manager module for HyprDynamicMonitors + Hyprland 0.57 Lua integration.

{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.myHome.hyprdynamicmonitors;

  # Hyprland 0.57 uses Lua configuration (hyprland.lua) and disables `hyprctl keyword`.
  # Delegate `hyprctl keyword monitor "<spec>"` to the shared parse_monitor.lua helper.
  hyprctlLuaShim = pkgs.writeShellScriptBin "hyprctl" ''
    if [[ "''${1:-}" == "keyword" && "''${2:-}" == "monitor" && -n "''${3:-}" ]]; then
      escaped="$(${pkgs.jq}/bin/jq -Rs . <<<"$3")"
      exec /run/current-system/sw/bin/hyprctl eval \
        "dofile(os.getenv('HOME') .. '/.config/hypr/parse_monitor.lua').apply(''${escaped})"
    fi
    exec /run/current-system/sw/bin/hyprctl "$@"
  '';

  extraFlags = lib.optionalString cfg.disablePowerEvents "--add-flags --disable-power-events";

  hyprdynamicmonitorsWrapped = pkgs.symlinkJoin {
    name = "hyprdynamicmonitors-wrapped";
    paths = [ pkgs.hyprdynamicmonitors ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/hyprdynamicmonitors \
        --prefix PATH : "${hyprctlLuaShim}/bin" \
        ${extraFlags}
    '';
  };
in
{
  options.myHome.hyprdynamicmonitors = {
    enable = lib.mkEnableOption "HyprDynamicMonitors daemon and writable repo symlinks";

    hostDir = lib.mkOption {
      type = lib.types.str;
      description = "Absolute path to the host directory under ~/Frank/home/hosts/<host>";
    };

    disablePowerEvents = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to pass --disable-power-events (for desktops without UPower).";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      hyprdynamicmonitorsWrapped
    ];

    # Out-of-store symlink pointing directly to the working tree so `hdm` and
    # `hyprdynamicmonitors run` save `config.toml` and `hyprconfigs/*.go.tmpl` in the repo.
    xdg.configFile."hyprdynamicmonitors".source =
      config.lib.file.mkOutOfStoreSymlink "${cfg.hostDir}/hyprdynamicmonitors";

    # Seed ~/.config/hypr/monitors.conf on first boot if missing; hyprdynamicmonitors
    # atomically replaces ~/.config/hypr/monitors.conf whenever it renders a profile.
    home.activation.seedHyprMonitorsConf = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [ ! -e "$HOME/.config/hypr/monitors.conf" ] && [ -f "${cfg.hostDir}/monitors.conf" ]; then
        mkdir -p "$HOME/.config/hypr"
        cp "${cfg.hostDir}/monitors.conf" "$HOME/.config/hypr/monitors.conf"
        chmod 600 "$HOME/.config/hypr/monitors.conf"
      fi
    '';

    systemd.user.services.hyprdynamicmonitors = {
      Unit = {
        Description = "HyprDynamicMonitors daemon";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        Type = "simple";
        ExecStart = "${hyprdynamicmonitorsWrapped}/bin/hyprdynamicmonitors run";
        Restart = "on-failure";
        RestartSec = 1;
      };
      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };
  };
}
