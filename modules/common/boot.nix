# Bootloader, Plymouth duck splash, kernel, initrd, and graphics defaults.

{
  lib,
  pkgs,
  modulesPath,
  ...
}:

let
  duckPlymouthTheme =
    pkgs.runCommand "plymouth-duck-theme"
      {
        nativeBuildInputs = [ pkgs.imagemagick ];
      }
      ''
        themeDir="$out/share/plymouth/themes/duck"
        mkdir -p "$themeDir"

        magick ${../../home/files/assets/cute-duck-transparent.gif} -coalesce "$themeDir/frame-%d.png"

        cat > "$themeDir/duck.plymouth" <<EOF
        [Plymouth Theme]
        Name=Duck
        Description=Animated transparent duck boot splash
        ModuleName=script

        [script]
        ImageDir=$themeDir
        ScriptFile=$themeDir/duck.script
        EOF

        cat > "$themeDir/duck.script" <<'EOF'
        // Pure black background (#000000)
        Window.SetBackgroundTopColor(0.0, 0.0, 0.0);
        Window.SetBackgroundBottomColor(0.0, 0.0, 0.0);

        frame_count = 15;
        for (i = 0; i < frame_count; i++)
          frames[i] = Image("frame-" + i + ".png");

        duck_sprite = Sprite(frames[0]);
        duck_sprite.SetX(Window.GetX() + Window.GetWidth()  / 2 - frames[0].GetWidth()  / 2);
        duck_sprite.SetY(Window.GetY() + Window.GetHeight() / 2 - frames[0].GetHeight() / 2);
        duck_sprite.SetZ(10);

        progress = 0;
        fun refresh_callback() {
          // Plymouth refreshes at 50 Hz; advancing every 2 ticks = 25 fps (4 cs/frame)
          duck_sprite.SetImage(frames[Math.Int(progress / 2) % frame_count]);
          progress++;
        }
        Plymouth.SetRefreshFunction(refresh_callback);

        // Keep LUKS / systemd password prompts visible below the duck
        prompt_sprite = Sprite();
        bullets_sprite = Sprite();

        fun display_normal_callback() {
          prompt_sprite.SetOpacity(0);
          bullets_sprite.SetOpacity(0);
        }

        fun display_password_callback(prompt, bullets) {
          prompt_img = Image.Text(prompt, 0.804, 0.839, 0.957);
          prompt_sprite.SetImage(prompt_img);
          prompt_sprite.SetX(Window.GetX() + Window.GetWidth() / 2 - prompt_img.GetWidth() / 2);
          prompt_sprite.SetY(Window.GetY() + Window.GetHeight() * 0.75);
          prompt_sprite.SetOpacity(1);

          dots = "";
          for (i = 0; i < bullets; i++)
            dots += "*";
          bullets_img = Image.Text(dots, 0.796, 0.651, 0.969);
          bullets_sprite.SetImage(bullets_img);
          bullets_sprite.SetX(Window.GetX() + Window.GetWidth() / 2 - bullets_img.GetWidth() / 2);
          bullets_sprite.SetY(Window.GetY() + Window.GetHeight() * 0.75 + 32);
          bullets_sprite.SetOpacity(1);
        }

        Plymouth.SetDisplayNormalFunction(display_normal_callback);
        Plymouth.SetDisplayPasswordFunction(display_password_callback);
        EOF
      '';
in
{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
  boot.loader.systemd-boot.enable = lib.mkDefault true;
  boot.loader.systemd-boot.configurationLimit = lib.mkDefault 10;
  boot.loader.efi.canTouchEfiVariables = lib.mkDefault true;
  boot.loader.efi.efiSysMountPoint = lib.mkDefault "/boot";

  # Animated duck splash; press Esc during boot/shutdown to toggle live logs.
  # UseSimpledrm=1 lets Plymouth draw on the EFI simpledrm framebuffer at ~1.2s
  # instead of waiting until amdgpu finishes modesetting at ~3.9s.
  boot.plymouth = {
    enable = lib.mkDefault true;
    theme = "duck";
    themePackages = [ duckPlymouthTheme ];
    extraConfig = ''
      UseSimpledrm=1
    '';
  };
  boot.kernelParams = [
    "quiet"
    "udev.log_priority=3"
    "rd.systemd.show_status=auto"
  ];
  boot.consoleLogLevel = 3;

  boot.initrd.supportedFilesystems = [ "btrfs" ];
  boot.supportedFilesystems = [ "btrfs" ];
  boot.initrd.availableKernelModules = lib.mkDefault [
    "nvme"
    "xhci_pci"
    "thunderbolt"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];
  boot.initrd.kernelModules = lib.mkDefault [
    "amdgpu"
    "btrfs"
  ];

  boot.tmp.useTmpfs = true;
  services.fstrim.enable = true;

  hardware.enableRedistributableFirmware = true;

  hardware.graphics = {
    enable = true;
    enable32Bit = true; # Steam
  };
}
