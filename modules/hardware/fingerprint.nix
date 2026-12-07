# Fingerprint reader support (fprintd + PAM + polkit + impermanence).

{ config, lib, ... }:

let
  cfg = config.mySystem.hardware.fingerprint;
in
{
  options.mySystem.hardware.fingerprint = {
    enable = lib.mkEnableOption "fingerprint reader authentication (fprintd)";
  };

  config = lib.mkIf cfg.enable {
    services.fprintd.enable = true;

    # Impermanence bind-mounts /var/lib/fprint, while fprintd.service also sets
    # StateDirectory=fprint. Clear StateDirectory so systemd doesn't queue a
    # conflicting stop/start on var-lib-fprint.mount during suspend.
    systemd.services.fprintd.serviceConfig = {
      StateDirectory = lib.mkForce "";
      ReadWritePaths = "/var/lib/fprint";
    };

    # Fingerprint or password. Never neither.
    # Disable fprintd on `login` (which greetd includes): pam_fprintd blocks the
    # PAM conversation waiting for a finger swipe before pam_unix can prompt for
    # a password, which leaves ReGreet's password box disabled.
    security.pam.services.login.fprintAuth = false;
    security.pam.services.sudo.fprintAuth = true;
    security.pam.services.polkit-1.fprintAuth = true;
    # hyprlock uses its own native D-Bus fingerprint auth (auth.fingerprint);
    # enabling pam_fprintd here too causes both to fight over Claim/Verify.
    security.pam.services.hyprlock.fprintAuth = false;

    security.polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if ((action.id == "net.reactivated.fprint.device.enroll" ||
             action.id == "net.reactivated.fprint.device.verify" ||
             action.id == "net.reactivated.fprint.device.setusername") &&
            subject.isInGroup("wheel")) {
          return polkit.Result.YES;
        }
      });
    '';

    environment.persistence."/persist".directories = [
      "/var/lib/fprint"
    ];
  };
}
