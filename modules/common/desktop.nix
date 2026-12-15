# Desktop environment (Hyprland + ReGreet), audio (PipeWire), keyboard, and fonts.

{ pkgs, lib, ... }:

{
  # ---------------------------------------------------------------- audio
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;
  };

  # ------------------------------------------------------------- desktop
  programs.hyprland.enable = true;
  programs.hyprland.withUWSM = true;
  programs.hyprland.xwayland.enable = true;
  programs.hyprlock.enable = true;
  services.hypridle.enable = true;

  services.greetd = {
    enable = true;
    settings.default_session = {
      user = "greeter";
      command = "dbus-run-session ${pkgs.cage}/bin/cage -s -mlast -d -- ${pkgs.regreet}/bin/regreet";
    };
  };

  services.displayManager.regreet = {
    enable = true;
    theme = {
      name = "catppuccin-mocha-mauve-standard";
      package = pkgs.catppuccin-gtk.override {
        variant = "mocha";
        accents = [ "mauve" ];
        size = "standard";
      };
    };
    font = {
      package = pkgs.inter;
      name = "Inter";
      size = 15;
    };
    cursorTheme = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
    };
    settings = {
      greeting = "";
      clock = true;
      commands = {
        reboot = [
          "systemctl"
          "reboot"
        ];
        poweroff = [
          "systemctl"
          "poweroff"
        ];
      };
    };
    extraCss = ''
      window {
        background-color: #1e1e2e;
      }
      box#main {
        background: rgba(24, 24, 37, 0.85);
        border-radius: 16px;
        padding: 40px 60px;
      }
      entry {
        border-radius: 8px;
        padding: 8px 12px;
        font-size: 15px;
      }
      button {
        border-radius: 8px;
        padding: 8px 16px;
      }
    '';
  };

  users.users.greeter.extraGroups = [ "video" ];

  services.xserver.xkb.layout = "de";
  services.xserver.xkb.variant = "neo_qwertz";
  console.useXkbConfig = true;

  # Tap CapsLock -> Escape; hold CapsLock -> CapsLock (Neo Mod3).
  # Tap Tab -> Tab; hold Tab -> Left Ctrl.
  services.kanata = {
    enable = true;
    keyboards.default = {
      extraDefCfg = "process-unmapped-keys yes";
      config = ''
        (defsrc
          caps
          tab
        )

        (defalias
          esc_caps (tap-hold-press 200 200 esc caps)
          tab_ctrl (tap-hold-press 200 200 tab lctrl)
        )

        (deflayer base
          @esc_caps
          @tab_ctrl
        )
      '';
    };
  };
  # Run as root (still sandboxed by DeviceAllow/PrivateNetwork/ProtectHome) because
  # karsten's udev rule sets /dev/uinput to OWNER="karsten-input", MODE="0600"
  # (clobbering kanata's MODE="0660", GROUP="uinput" rule in 99-local.rules).
  # Without CAP_DAC_OVERRIDE, even root fails to open /dev/uinput.
  systemd.services.kanata-default.serviceConfig = {
    DynamicUser = lib.mkForce false;
    PrivateUsers = lib.mkForce false;
    CapabilityBoundingSet = lib.mkForce [ "CAP_DAC_OVERRIDE" ];
  };

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    # Electron (Discord/Vesktop) often ignores hyprland-portals.conf and uses
    # `common`. Without this, gtk can win lexicographically and ScreenCast is empty.
    config.common = {
      default = [
        "hyprland"
        "gtk"
      ];
      "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
      "org.freedesktop.impl.portal.ScreenCast" = [ "hyprland" ];
      "org.freedesktop.impl.portal.Screenshot" = [ "hyprland" ];
    };
  };

  # Restart xdg-desktop-portal-hyprland whenever pipewire restarts (e.g. on switch)
  # so it doesn't hold a stale PipeWire connection and time out on ScreenCast.
  systemd.user.services.xdg-desktop-portal-hyprland = {
    partOf = [ "pipewire.service" ];
    after = [ "pipewire.service" ];
  };

  services.gnome.gnome-keyring.enable = true;
  security.pam.services.login.enableGnomeKeyring = true;

  # ------------------------------------------------------------- fonts
  fonts.packages = with pkgs; [
    meslo-lgs-nf
    nerd-fonts.jetbrains-mono
    nerd-fonts.caskaydia-cove
    noto-fonts
    noto-fonts-color-emoji
  ];
  # waybar/style.css asks for this family name. The package ships the Mono face.
  fonts.fontconfig.localConf = ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "fonts.dtd">
    <fontconfig>
      <alias>
        <family>MesloLGS Nerd Font Mono Bold</family>
        <prefer><family>MesloLGS Nerd Font Mono</family></prefer>
      </alias>
    </fontconfig>
  '';

  environment.sessionVariables = {
    UWSM_SILENT_START = "1";
    NIXOS_OZONE_WL = "1";
    MOZ_ENABLE_WAYLAND = "1";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
  };

  # Needed in system PATH so systemd user services like hypridle.service (and hyprlock) can find them.
  environment.systemPackages = with pkgs; [
    brightnessctl
    fortune
  ];
}
