# Pro-audio & multitrack USB mixer tuning (realtime scheduling, 44.1–96 kHz rates, Allen & Heath SQ clock priority).

{ config, lib, ... }:

let
  cfg = config.mySystem.hardware.proAudio;
in
{
  options.mySystem.hardware.proAudio = {
    enable = lib.mkEnableOption "pro-audio realtime tuning and multitrack USB mixer support";
  };

  config = lib.mkIf cfg.enable {
    boot.kernelParams = [ "threadirqs" ];

    security.pam.loginLimits = [
      {
        domain = "@audio";
        item = "memlock";
        type = "-";
        value = "unlimited";
      }
      {
        domain = "@audio";
        item = "rtprio";
        type = "-";
        value = "95";
      }
    ];

    services.pipewire = {
      extraConfig.pipewire."92-sample-rates" = {
        "context.properties" = {
          "default.clock.allowed-rates" = [
            44100
            48000
            88200
            96000
          ];
        };
      };

      wireplumber.extraConfig."51-sq-usb-audio" = {
        "monitor.alsa.rules" = [
          {
            matches = [
              { "node.name" = "~alsa_(output|input)\\.usb-Allen_Heath_Ltd_SQ-.*"; }
            ];
            actions = {
              update-props = {
                # Keep the SQ mixer as master clock over internal laptop mics/speakers.
                "priority.driver" = 2500;
                "api.alsa.period-size" = 512;
                "api.alsa.headroom" = 512;
                "session.suspend-timeout-seconds" = 0;
              };
            };
          }
        ];
      };
    };
  };
}
