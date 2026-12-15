# home/home.nix -- user environment for qajus

{ pkgs, config, revdiff, wayland-bongocat, rustdeskPublicKeyFile, ... }:

let
  files = ./files;

  shellAliases = {
    ls = "ls --color=auto";
    pws = "powerprofilesctl set power-saver";
    pwb = "powerprofilesctl set balanced";
    pwp = "powerprofilesctl set performance";
    pw = "powerprofilesctl";
    mdcat = "mdcat --paginate";
    grep = "grep --color=auto";
    ssh = "kitten ssh";
    vim = "nvim";
    hdm = "hyprdynamicmonitors tui";
    zed = "zeditor";
    rebuild = "cd ~/Frank/ && git add -A && ${pkgs.nh}/bin/nh os switch ~/Frank && systemctl --user restart elephant.service walker.service";
    sys-update = "${pkgs.nh}/bin/nh os switch --update ~/Frank && systemctl --user restart elephant.service walker.service";
  };

  commonShellInit = ''
    [[ -f "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

    export EDITOR="nvim"
    export DIRENV_LOG_FORMAT=""

    if [[ -f "$HOME/.Garmin/ConnectIQ/current-sdk.cfg" ]]; then
      export PATH="$PATH:$(cat "$HOME/.Garmin/ConnectIQ/current-sdk.cfg")/bin"
    fi
    if command -v go >/dev/null 2>&1; then
      export PATH="$PATH:''${GOPATH:-$HOME/go}/bin"
    fi
  '';

  devenvHookZsh = pkgs.runCommand "devenv-hook.zsh" { } ''
    ${pkgs.devenv}/bin/devenv hook zsh > "$out"
  '';

  themeCmd = pkgs.writeShellApplication {
    name = "theme";
    runtimeInputs = [ pkgs.dconf pkgs.kitty ];
    text = ''
      apply_kitty() {
        local conf="$HOME/.config/kitty/$1"
        ln -sfn "$conf" "$HOME/.config/kitty/current-theme.conf"
        local sock
        for sock in /tmp/kitty-*; do
          [[ -S "$sock" ]] && kitten @ --to "unix:$sock" set-colors --all --configured "$conf" 2>/dev/null || true
        done
      }

      set_dark() {
        dconf write /org/gnome/desktop/interface/color-scheme "'prefer-dark'"
        dconf write /org/gnome/desktop/interface/gtk-theme "'Adwaita-dark'"
        apply_kitty dark-theme.conf
        echo "dark"
      }

      set_light() {
        dconf write /org/gnome/desktop/interface/color-scheme "'prefer-light'"
        dconf write /org/gnome/desktop/interface/gtk-theme "'Adwaita'"
        apply_kitty light-theme.conf
        echo "light"
      }

      current() {
        local val
        val="$(dconf read /org/gnome/desktop/interface/color-scheme 2>/dev/null || echo "'prefer-dark'")"
        if [[ "$val" == "'prefer-light'" ]]; then
          echo "light"
        else
          echo "dark"
        fi
      }

      case "''${1:-toggle}" in
        dark) set_dark ;;
        light) set_light ;;
        status) current ;;
        toggle)
          if [[ "$(current)" == "dark" ]]; then
            set_light
          else
            set_dark
          fi
          ;;
        *)
          echo "usage: theme [dark|light|toggle|status]" >&2
          exit 1
          ;;
      esac
    '';
  };

  darkCmd = pkgs.writeShellScriptBin "dark" ''
    exec ${themeCmd}/bin/theme dark
  '';

  lightCmd = pkgs.writeShellScriptBin "light" ''
    exec ${themeCmd}/bin/theme light
  '';

  bongocatPkg = wayland-bongocat.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ../packages/bongocat-space-both-paws.patch ];
  });

  wakeHeinzCmd = pkgs.writeShellApplication {
    name = "wake-heinz";
    runtimeInputs = [
      pkgs.iproute2
      pkgs.gnugrep
      pkgs.openssh
      pkgs.systemd
    ];
    text = ''
      in_home_network() {
        ip -4 -o addr show | grep -qE 'inet 192\.168\.10\.'
      }

      vpn_connected() {
        systemctl is-active --quiet wg-quick-frank || ip link show dev frank >/dev/null 2>&1
      }

      if ! in_home_network && ! vpn_connected; then
        echo "Not Connected to Homenetwork" >&2
        exit 1
      fi

      exec ssh renate "wakeonlan -i 192.168.10.255 10:7c:61:4b:69:db"
    '';
  };
in
{
  imports = [
    ./modules/hyprdynamicmonitors.nix
    ./modules/rustdesk.nix
    ./ssh.nix
    ./modules/antigravity.nix
    ./modules/discord.nix
  ];

  home.username = "qajus";
  home.homeDirectory = "/home/qajus";
  home.stateVersion = "25.11";

  myHome.rustdesk = {
    enable = true;
    server = "rustdesk.rudiregentonne.de";
    publicKeyFile = rustdeskPublicKeyFile;
  };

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
      "application/pdf" = "firefox.desktop";
      "text/html" = "firefox.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "x-scheme-handler/about" = "firefox.desktop";
      "x-scheme-handler/unknown" = "firefox.desktop";
    };
  };

  programs.zsh = {
    enable = true;
    inherit shellAliases;
    completionInit = ''
      autoload -Uz compinit
      if [[ -n ''${ZDOTDIR:-$HOME}/.zcompdump(#qN.mh+24) ]]; then
        compinit
      else
        compinit -C
      fi
    '';
    initContent = ''
      ${commonShellInit}
      eval "$(zoxide init zsh)"
      eval "$(fzf --zsh)"

      if [[ -o interactive ]] && command -v fortune >/dev/null 2>&1 && command -v cowsay >/dev/null 2>&1; then
        fortune -s | cowsay -f stegosaurus
      fi

      source ${devenvHookZsh}
    '';
  };

  programs.bash = {
    enable = true;
    inherit shellAliases;
    initExtra = ''
      ${commonShellInit}
      if [[ -t 1 ]] && command -v fortune >/dev/null 2>&1 && command -v cowsay >/dev/null 2>&1; then
        fortune -s | cowsay -f stegosaurus
      fi
    '';
  };

  programs.starship = {
    enable = true;
    settings = {
      palette = "catppuccin_mocha";

      palettes.catppuccin_mocha = {
        rosewater = "#f5e0dc";
        flamingo = "#f2cdcd";
        pink = "#f5c2e7";
        mauve = "#cba6f7";
        red = "#f38ba8";
        maroon = "#eba0ac";
        peach = "#fab387";
        yellow = "#f9e2af";
        green = "#a6e3a1";
        teal = "#94e2d5";
        sky = "#89dceb";
        sapphire = "#74c7ec";
        blue = "#89b4fa";
        lavender = "#b4befe";
        text = "#cdd6f4";
        subtext1 = "#bac2de";
        subtext0 = "#a6adc8";
        overlay2 = "#9399b2";
        overlay1 = "#7f849c";
        overlay0 = "#6c7086";
        surface2 = "#585b70";
        surface1 = "#45475a";
        surface0 = "#313244";
        base = "#1e1e2e";
        mantle = "#181825";
        crust = "#11111b";
      };

      format = "[](red)$directory[](fg:red bg:yellow)$git_branch$git_status[](fg:yellow bg:blue)$nix_shell[ ](fg:blue)$cmd_duration$line_break$character";

      directory = {
        style = "bg:red fg:crust bold";
        format = "[ $path ]($style)";
        read_only = " 󰌾";
        read_only_style = "bg:red fg:crust bold";
      };

      git_branch = {
        symbol = " ";
        style = "bg:yellow fg:crust bold";
        format = "[ $symbol$branch ]($style)";
      };

      git_status = {
        style = "bg:yellow fg:crust bold";
        format = "([$all_status$ahead_behind ]($style))";
      };

      nix_shell = {
        symbol = "❄️ ";
        style = "bg:blue fg:crust bold";
        format = "[ $symbol$state( \\($name\\)) ]($style)";
      };

      cmd_duration = {
        style = "bold yellow";
        format = "[󱎫 $duration ]($style)";
      };

      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
        vimcmd_symbol = "[❮](bold lavender)";
      };
    };
  };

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
    settings = {
      background_opacity = "0.9";
      bold_font = "auto";
      italic_font = "auto";
      bold_italic_font = "auto";
      allow_remote_control = "socket-only";
      listen_on = "unix:/tmp/kitty";
      cursor_trail = 3;
      cursor_trail_decay = "0.1 0.4";
      cursor_trail_start_threshold = 2;
    };
    keybindings = {
      "ctrl+plus" = "change_font_size all +2.0";
      "ctrl+kp_add" = "change_font_size all +2.0";
      "ctrl+minus" = "change_font_size all -2.0";
      "ctrl+kp_subtract" = "change_font_size all -2.0";
      "ctrl+0" = "change_font_size all 0";
      "ctrl+kp_0" = "change_font_size all 0";
      "XF86AudioMedia" = "send_text all fuck\\r";
    };
    extraConfig = "include current-theme.conf";
  };
  services.swaync.enable = true;
  services.hyprpolkitagent.enable = true;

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
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
    HYPRSHOT_DIR = "${config.home.homeDirectory}/Media/Screenshots";
  };

  systemd.user.tmpfiles.rules = [
    "d ${config.home.homeDirectory}/Media/Screenshots 0755 qajus users -"
    "d ${config.home.homeDirectory}/.cache/lf 0700 qajus users -"
    "d ${config.home.homeDirectory}/.config/discord/discord_asset_cache/openh264 0700 qajus users -"
    "L+ ${config.home.homeDirectory}/.config/discord/discord_asset_cache/openh264/libopenh264-2.5.1-linux64.7.so - - - - ${pkgs.openh264}/lib/libopenh264.so.7"
    "L+ ${config.home.homeDirectory}/.config/kitty/current-theme.conf - - - - ${config.home.homeDirectory}/.config/kitty/dark-theme.conf"
  ];

  xdg.configFile."uwsm/env".source =
    "${config.home.sessionVariablesPackage}/etc/profile.d/hm-session-vars.sh";

  programs.nix-index.enable = true;
  programs.nix-index-database.comma.enable = true;

  programs.pay-respects = {
    enable = true;
    enableZshIntegration = true;
    enableBashIntegration = true;
    options = [
      "--alias"
      "fuck"
    ];
  };

  programs.yazi = {
    enable = true;
    shellWrapperName = "y";
    enableZshIntegration = true;
    enableBashIntegration = true;
    extraPackages = [ pkgs.ouch ];
    plugins.ouch = {
      package = pkgs.yaziPlugins.ouch;
    };
    settings = {
      mgr = {
        sort_by = "mtime";
        sort_reverse = true;
        sort_dir_first = false;
      };
      plugin.prepend_previewers = [
        { mime = "application/*zip"; run = "ouch"; }
        { mime = "application/x-tar"; run = "ouch"; }
        { mime = "application/x-bzip2"; run = "ouch"; }
        { mime = "application/x-7z-compressed"; run = "ouch"; }
        { mime = "application/x-rar"; run = "ouch"; }
        { mime = "application/x-xz"; run = "ouch"; }
        { mime = "application/gzip"; run = "ouch"; }
      ];
      opener.markdown = [
        { run = ''mdcat --paginate "$@"''; block = true; desc = "Read markdown (mdcat)"; }
      ];
      open.prepend_rules = [
        { url = "*.md"; use = "markdown"; }
        { url = "*.markdown"; use = "markdown"; }
      ];
    };
    keymap.mgr.prepend_keymap = [
      { on = [ "e" ]; run = ''shell --block -- $EDITOR "$@"''; desc = "Edit in $EDITOR"; }
      { on = [ "y" "y" ]; run = "yank"; desc = "Yank (copy) selected files"; }
      { on = [ "y" "p" ]; run = ''shell -- printf '%s' "$0" | wl-copy''; desc = "Copy full path"; }
      { on = [ "y" "n" ]; run = ''shell -- printf '%s' "$(basename "$0")" | wl-copy''; desc = "Copy filename"; }
      { on = [ "y" "d" ]; run = ''shell -- printf '%s' "$(dirname "$0")" | wl-copy''; desc = "Copy dirname"; }
      { on = [ "x" "x" ]; run = ''shell --confirm -- ouch decompress -y "$@"''; desc = "Extract archive here"; }
      { on = [ "x" "n" ]; run = ''shell --confirm -- sh -c 'for f in "$@"; do d="''${f%.*}"; d="''${d%.tar}"; mkdir -p "$d" && ouch decompress -y -d "$d" "$f"; done' _ "$@"''; desc = "Extract archive to dir"; }
      { on = [ "x" "z" ]; run = ''shell --confirm -- sh -c 'ouch compress "$@" "$(basename "$PWD").zip"' _ "$@"''; desc = "Compress to zip"; }
      { on = [ "x" "t" ]; run = ''shell --confirm -- sh -c 'ouch compress "$@" "$(basename "$PWD").tar.gz"' _ "$@"''; desc = "Compress to tar.gz"; }
    ];
  };

  programs.mpv = {
    enable = true;
    config = {
      image-display-duration = "inf";
    };
  };

  home.packages = with pkgs; [
    config.programs.home-manager.package
    devenv
    walker
    elephant
    networkmanager_dmenu
    libqalculate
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
    android-tools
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
    qpwgraph
    solaar
    opencode
    gimp
    davfs2
    threema-desktop
    gnome-network-displays
    revdiff.packages.${pkgs.stdenv.hostPlatform.system}.default
    bongocatPkg
    gnupg
    themeCmd
    darkCmd
    lightCmd
    wakeHeinzCmd
    antigravity-cli

    # core CLI / terminal
    kitty
    file
    which
    xz
    zstd
    bzip2

    # rust. Not Node, not a JDK.
    cargo
    rustc
    clippy
    rust-analyzer
    rsync
    bun
    python3
    uv
    pipx
    go
    dotnet-sdk
    neovim
    gcc
    tree-sitter
    cmake
    pkg-config
    gnumake

    _7zz
    fortune
    lolcat
    cowsay
    freecad
    calculix-ccx
    openconnect
    orca-slicer
    podman-compose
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
    vesktop
    gram
    heroic
    inkscape
    jetbrains.idea
    mission-center
    nmap
    obsidian
    nerd-fonts.caskaydia-cove
  ];

  xdg.configFile = {
    "hypr/hyprland.lua".source = "${files}/hypr/hyprland.lua";
    "hypr/xdph.conf".source = "${files}/hypr/xdph.conf";
    "hypr/parse_monitor.lua".source = "${files}/hypr/parse_monitor.lua";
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
    "waybar/workspaces.sh" = {
      source = "${files}/waybar/workspaces.sh";
      executable = true;
    };
    "waybar/blank.png".source = "${files}/waybar/blank.png";
    "waybar/bongocat.conf".source = "${files}/waybar/bongocat.conf";

    "kitty/dark-theme.conf".source = "${pkgs.kitty-themes}/share/kitty-themes/themes/Catppuccin-Mocha.conf";
    "kitty/light-theme.conf".source = "${pkgs.kitty-themes}/share/kitty-themes/themes/Catppuccin-Latte.conf";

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

    "nvim" = {
      source = "${files}/nvim";
      recursive = true;
    };
    "containers" = {
      source = "${files}/podman";
      recursive = true;
    };
  };

  systemd.user.services.elephant = {
    Unit = {
      Description = "Elephant Data Provider and Executor";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "simple";
      ExecStart = "${pkgs.elephant}/bin/elephant";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };

  systemd.user.services.walker = {
    Unit = {
      Description = "Walker Daemon Service";
      PartOf = [ "graphical-session.target" ];
      After = [
        "graphical-session.target"
        "elephant.service"
      ];
    };
    Service = {
      Type = "simple";
      ExecStart = "${pkgs.walker}/bin/walker --gapplication-service";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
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

  systemd.user.services.wayland-bongocat = {
    Unit = {
      Description = "Wayland Bongo Cat Overlay for Waybar";
      PartOf = [ "graphical-session.target" "waybar.service" ];
      After = [ "graphical-session.target" "waybar.service" ];
    };
    Service = {
      Type = "simple";
      ExecStart = "${bongocatPkg}/bin/bongocat --watch-config --config ${config.xdg.configHome}/waybar/bongocat.conf";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install = {
      WantedBy = [ "graphical-session.target" "waybar.service" ];
    };
  };

  xdg.dataFile."wallpapers/wallpaper.jpg".source = "${files}/assets/wallpaper.jpg";
  xdg.dataFile."wallpapers/dominik.jpg".source = "${files}/assets/dominik.jpg";
}
