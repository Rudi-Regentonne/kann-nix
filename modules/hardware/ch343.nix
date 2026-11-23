# WCH CH343 USB-to-UART kernel driver (replaces cdc_acm for 1a86:55d3 -> /dev/ttyCH343USB*).

{ config, lib, ... }:

let
  cfg = config.mySystem.hardware.ch343;

  ch343Pkg = config.boot.kernelPackages.callPackage (
    {
      stdenv,
      fetchFromGitHub,
      kernel,
    }:
    stdenv.mkDerivation {
      pname = "ch343";
      version = "unstable-2026-b5515b9";

      src = fetchFromGitHub {
        owner = "WCHSoftGroup";
        repo = "ch343ser_linux";
        rev = "b5515b91110f30b8c1a7423674c2dc88f1069a29";
        hash = "sha256-o/7PT0u619hGIi6wOc3AupDoclLzRfOg8FRaMsRo+58=";
      };

      sourceRoot = "source/driver";
      nativeBuildInputs = kernel.moduleBuildDependencies;

      buildPhase = ''
        runHook preBuild
        make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
          M=$(pwd) \
          ${lib.escapeShellArgs kernel.commonMakeFlags} \
          modules
        runHook postBuild
      '';

      installPhase = ''
        runHook preInstall
        make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
          M=$(pwd) \
          ${lib.escapeShellArgs kernel.commonMakeFlags} \
          INSTALL_MOD_PATH=$out \
          modules_install
        runHook postInstall
      '';
    }
  ) { };
in
{
  options.mySystem.hardware.ch343 = {
    enable = lib.mkEnableOption "WCH CH343 USB-to-UART kernel driver (ch343ser_linux)";
  };

  config = lib.mkIf cfg.enable {
    boot.extraModulePackages = [ ch343Pkg ];
    boot.kernelModules = [ "ch343" ];

    services.udev.extraRules = ''
      SUBSYSTEM=="tty", KERNEL=="ttyCH343USB*", GROUP="dialout", MODE="0660"
    '';
  };
}
