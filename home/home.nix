# home/home.nix -- user environment for qajus

{ pkgs, config, ... }:

let
  files = ./files;
in
{
  home.username = "qajus";
  home.homeDirectory = "/home/qajus";
  home.stateVersion = "25.11";

  programs.home-manager.enable = true;

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    silent = true;
    stdlib = ''
      eval "$(${pkgs.devenv}/bin/devenv direnvrc | ${pkgs.gnused}/bin/sed 's/_nix_/_devenv_/g')"
    '';
  };

  programs.firefox = {
    enable = true;
    configPath = ".mozilla/firefox";
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "firefox.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "x-scheme-handler/about" = "firefox.desktop";
      "x-scheme-handler/unknown" = "firefox.desktop";
    };
  };

  programs.zsh = {
    enable = true;
    shellAliases = {
      ls = "ls --color=auto";
      pws = "powerprofilesctl set power-saver";
      pwb = "powerprofilesctl set balanced";
      pwp = "powerprofilesctl set performance";
      pw = "powerprofilesctl";
      mdcat = "mdcat --paginate";
      grep = "grep --color=auto";
      ssh = "kitten ssh";
      vpn = "sudo vpnc /etc/vpnc/fritz.conf";
      vim = "nvim";
      hdm = "hyprdynamicmonitors tui";
      zed = "zeditor";
      sys-switch = "sudo nixos-rebuild switch --flake ~/Frank";
      sys-update = "nix flake update --flake ~/Frank && sudo nixos-rebuild switch --flake ~/Frank";
    };
    initContent = ''
      lfcd() {
        cd "$(command lf -print-last-dir "$@")"
      }

      [[ -f "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

      export EDITOR="nvim"
      export DIRENV_LOG_FORMAT=""

      if [[ -f "$HOME/.Garmin/ConnectIQ/current-sdk.cfg" ]]; then
        export PATH="$PATH:$(cat "$HOME/.Garmin/ConnectIQ/current-sdk.cfg")/bin"
      fi
      if command -v go >/dev/null 2>&1; then
        export PATH="$PATH:$(go env GOPATH 2>/dev/null)/bin"
      fi

      eval "$(zoxide init zsh)"
      eval "$(fzf --zsh)"

      if [[ -o interactive ]] && command -v fortune >/dev/null 2>&1 && command -v cowsay >/dev/null 2>&1; then
        fortune -s | cowsay -f stegosaurus
      fi

      eval "$(devenv hook zsh)"
    '';
  };

  programs.bash = {
    enable = true;
    shellAliases = {
      ls = "ls --color=auto";
      mdcat = "mdcat --paginate";
      grep = "grep --color=auto";
      ssh = "kitten ssh";
      vpn = "sudo vpnc /etc/vpnc/fritz.conf";
      vim = "nvim";
      hdm = "hyprdynamicmonitors tui";
      zed = "zeditor";
      sys-switch = "sudo nixos-rebuild switch --flake ~/Frank";
      sys-update = "nix flake update --flake ~/Frank && sudo nixos-rebuild switch --flake ~/Frank";
    };
    initExtra = ''
      lfcd() {
        cd "$(command lf -print-last-dir "$@")"
      }

      [[ -f "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

      export EDITOR="nvim"
      export DIRENV_LOG_FORMAT=""

      if [[ -f "$HOME/.Garmin/ConnectIQ/current-sdk.cfg" ]]; then
        export PATH="$PATH:$(cat "$HOME/.Garmin/ConnectIQ/current-sdk.cfg")/bin"
      fi
      if command -v go >/dev/null 2>&1; then
        export PATH="$PATH:$(go env GOPATH 2>/dev/null)/bin"
      fi

      if [[ -t 1 ]] && command -v fortune >/dev/null 2>&1 && command -v cowsay >/dev/null 2>&1; then
        fortune -s | cowsay -f stegosaurus
      fi
    '';
  };

  programs.starship.enable = true;

  programs.git = {
    enable = true;
    settings = {
      user.name = "Rudi Regentonne";
      user.email = "116655346+Rudi-Regentonne@users.noreply.github.com";
      init.defaultBranch = "main";
      pull.rebase = true;
      alias = {
        st = "status";
        co = "checkout";
        lg = "log --graph --oneline --decorate";
      };
    };
  };

  programs.kitty = {
    enable = true;
    font = {
      name = "Caskaydia Cove Nerd Font";
      size = 12;
    };
    themeFile = "Catppuccin-Mocha";
    settings = {
      background_opacity = "0.9";
      bold_font = "auto";
      italic_font = "auto";
      bold_italic_font = "auto";
    };
  };
  services.swaync.enable = true;

  fonts.fontconfig.enable = true;

  home.pointerCursor = {
    enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Ice";
    size = 24;
    gtk.enable = true;
    x11.enable = true;
    hyprcursor.enable = true;
  };

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
      gtk-theme = "Adwaita-dark";
    };
  };

  gtk = {
    enable = true;
    theme = {
      name = "Adwaita-dark";
      package = pkgs.gnome-themes-extra;
    };
    gtk3.extraConfig = {
      gtk-application-prefer-dark-theme = 1;
    };
    gtk4.theme = config.gtk.theme;
    gtk4.extraConfig = {
      gtk-application-prefer-dark-theme = 1;
    };
  };

  home.sessionVariables = {
    MOZ_ENABLE_WAYLAND = "1";
    NIXOS_OZONE_WL = "1";
    GTK_THEME = "Adwaita-dark";
  };

  xdg.configFile."uwsm/env".source =
    "${config.home.sessionVariablesPackage}/etc/profile.d/hm-session-vars.sh";

  # lf is installed as a package. The module would also write lfrc and collide
  # with the files below.
  home.packages = with pkgs; [
    config.programs.home-manager.package
    devenv
    walker
    elephant
    networkmanager_dmenu
    libqalculate
    lf
    fd
    ripgrep
    bat
    mdcat
    fzf
    eza
    zoxide
    git
    github-cli
    lazygit
    delta
    nushell
    htop
    (btop.override { rocmSupport = true; })
    jq
    yq
    tree
    man
    pciutils
    usbutils
    lm_sensors
    smartmontools
    brightnessctl
    playerctl
    hyprshot
    grim
    slurp
    swappy
    kanshi
    wl-clipboard
    xdg-utils
    hyprpaper
    waybar
    kdePackages.dolphin
    kdePackages.gwenview
    kdePackages.qtwayland
    socat
    pavucontrol
    solaar
    opencode

    # lf preview / cleaner
    p7zip
    unrar
    unzip
    xz
    poppler
    librsvg
    file
    ffmpegthumbnailer
    exiftool
    odt2txt
    catdocx
    gnumeric
    catdoc
    transmission_4
    kitty
    trash-cli
    zstd
    bzip2
    which

    # rust. Not Node, not a JDK.
    cargo
    rustc
    clippy
    rust-analyzer
    bun
    python3
    uv
    pipx
    go
    zig
    dotnet-sdk
    neovim
    gcc
    tree-sitter
    cmake
    pkg-config
    gnumake

    _7zz
    fortune
    cowsay
    openconnect
    orca-slicer
    podman-compose
    qjackctl
    rustdesk-flutter
    scrcpy
    signal-desktop
    sl
    spotify
    thunderbird
    typst
    yt-dlp
    zed-editor
    zotero
    bitwarden-desktop
    bitwarden-cli
    chromium
    vscode
    discord
    gram
    heroic
    inkscape
    jetbrains.idea
    mission-center
    nmap
    obsidian
    hyprdynamicmonitors
    nerd-fonts.caskaydia-cove
  ];

  xdg.configFile = {
    "lf/lfrc".source = "${files}/lf/lfrc";
    "lf/preview" = {
      source = "${files}/lf/preview";
      executable = true;
    };
    "lf/cleaner" = {
      source = "${files}/lf/cleaner";
      executable = true;
    };
    "lf/icons".source = "${files}/lf/icons";

    "hypr/hyprland.conf".source = "${files}/hypr/hyprland.conf";
    "hypr/hyprland.lua".source = "${files}/hypr/hyprland.lua";
    "hypr/monitors.conf".source = "${files}/hypr/monitors.conf";
    "hypr/hypridle.conf".source = "${files}/hypr/hypridle.conf";
    "hypr/hyprlock.conf".source = "${files}/hypr/hyprlock.conf";
    "hypr/hyprpaper.conf".source = "${files}/hypr/hyprpaper.conf";

    "waybar/config.jsonc".source = "${files}/waybar/config.jsonc";
    "waybar/style.css".source = "${files}/waybar/style.css";
    "waybar/mocha.css".source = "${files}/waybar/mocha.css";
    "waybar/waybar-helper.sh" = {
      source = "${files}/waybar/waybar-helper.sh";
      executable = true;
    };
    "waybar/waybar-dnd.sh" = {
      source = "${files}/waybar/waybar-dnd.sh";
      executable = true;
    };
    "waybar/waybar-dnd-toggle.sh" = {
      source = "${files}/waybar/waybar-dnd-toggle.sh";
      executable = true;
    };
    "waybar/icon.sh" = {
      source = "${files}/waybar/icon.sh";
      executable = true;
    };
    "waybar/blank.png".source = "${files}/waybar/blank.png";

    "walker/config.toml".source = "${files}/walker/config.toml";

    "elephant/websearch.toml".source = "${files}/elephant/websearch.toml";
    "elephant/desktopapplications.toml".source = "${files}/elephant/desktopapplications.toml";
    "elephant/calc.toml".source = "${files}/elephant/calc.toml";
    "elephant/files.toml".source = "${files}/elephant/files.toml";
    "elephant/bluetooth.toml".source = "${files}/elephant/bluetooth.toml";
    "elephant/clipboard.toml".source = "${files}/elephant/clipboard.toml";
    "elephant/firefox-search.sh" = {
      source = "${files}/elephant/firefox-search.sh";
      executable = true;
    };

    "networkmanager-dmenu/config.ini".source = "${files}/networkmanager-dmenu/config.ini";
    "networkmanager-dmenu/walker" = {
      source = "${files}/networkmanager-dmenu/walker";
      executable = true;
    };

    "hyprdynamicmonitors".source = "${files}/hyprdynamicmonitors";

    "nvim" = {
      source = "${files}/nvim";
      recursive = true;
    };
  };

  systemd.user.services.elephant = {
    Unit = {
      Description = "Elephant Data Provider and Executor";
    };
    Service = {
      Type = "simple";
      ExecStart = "${pkgs.elephant}/bin/elephant";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };

  systemd.user.services.walker = {
    Unit = {
      Description = "Walker Daemon Service";
      After = [ "elephant.service" ];
    };
    Service = {
      Type = "simple";
      ExecStart = "${pkgs.walker}/bin/walker --gapplication-service";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };

  systemd.user.services.waybar = {
    Unit = {
      Description = "Waybar status bar";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "simple";
      ExecStart = "${pkgs.waybar}/bin/waybar";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };

  xdg.dataFile."wallpapers/wallpaper.jpg".source = "${files}/assets/wallpaper.jpg";
  xdg.dataFile."wallpapers/dominik.jpg".source = "${files}/assets/dominik.jpg";
}
