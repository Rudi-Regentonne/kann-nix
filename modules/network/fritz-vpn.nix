{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  cfg = config.services.fritz-vpn;

  vpncScript = pkgs.writeShellScript "fritz-vpn-vpnc" ''
    set -euo pipefail

    PATH="${
      makeBinPath [
        pkgs.iproute2
        pkgs.coreutils
      ]
    }:$PATH"

    case "''${reason:-}" in
      connect)
        ip link set dev "$TUNDEV" up
        if [ -n "''${INTERNAL_IP4_ADDRESS:-}" ]; then
          plen="''${INTERNAL_IP4_NETMASKLEN:-32}"
          ip addr replace "$INTERNAL_IP4_ADDRESS/$plen" dev "$TUNDEV"
        fi
        ip route replace "${cfg.subnet}" dev "$TUNDEV"
        ;;
      disconnect)
        ip route del "${cfg.subnet}" dev "$TUNDEV" 2>/dev/null || true
        ;;
    esac
  '';
in
{
  options.services.fritz-vpn = {
    enable = mkEnableOption "FritzBox IPsec/Xauth split-tunnel VPN via vpnc";

    interface = mkOption {
      type = types.str;
      default = "fritz0";
      description = "Tunnel interface name.";
    };

    subnet = mkOption {
      type = types.str;
      default = "192.168.178.0/24";
      description = "Remote FritzBox LAN subnet routed through this tunnel.";
    };
  };

  config = mkIf cfg.enable {
    boot.kernelModules = [ "tun" ];

    sops.secrets = {
      "fritz-vpn-gateway" = { };
      "fritz-vpn-id" = { };
      "fritz-vpn-secret" = { };
      "fritz-vpn-username" = { };
      "fritz-vpn-password" = { };
    };

    sops.templates."fritz-vpn.conf" = {
      content = ''
        IPSec gateway ${config.sops.placeholder."fritz-vpn-gateway"}
        IPSec ID ${config.sops.placeholder."fritz-vpn-id"}
        IPSec secret ${config.sops.placeholder."fritz-vpn-secret"}
        Xauth username ${config.sops.placeholder."fritz-vpn-username"}
        Xauth password ${config.sops.placeholder."fritz-vpn-password"}
        IKE Authmode psk
        DPD idle timeout (our side) 60
      '';
      owner = "root";
      group = "root";
      mode = "0400";
    };

    systemd.services.fritz-vpn = {
      description = "FritzBox IPsec/Xauth split-tunnel VPN (vpnc)";
      after = [
        "network-online.target"
        "sops-nix.service"
      ];
      wants = [ "network-online.target" ];

      serviceConfig = {
        Type = "simple";
        ExecStart = "${pkgs.vpnc}/bin/vpnc --no-detach --local-port 0 --ifname ${cfg.interface} --script ${vpncScript} ${
          config.sops.templates."fritz-vpn.conf".path
        }";
        Restart = "always";
        RestartSec = "15s";
        PrivateTmp = true;
        AmbientCapabilities = "CAP_NET_ADMIN CAP_NET_RAW CAP_NET_BIND_SERVICE";
        CapabilityBoundingSet = "CAP_NET_ADMIN CAP_NET_RAW CAP_NET_BIND_SERVICE";
      };
    };

    networking.firewall.trustedInterfaces = [ cfg.interface ];
  };
}
