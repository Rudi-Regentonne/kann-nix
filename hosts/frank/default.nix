# Host configuration for "Frank" (Framework 13, AMD Ryzen 5 7640U).

{ inputs, ... }:

{
  imports = [
    inputs.nixos-hardware.nixosModules.framework-13-7040-amd
    ./disk.nix
  ];

  networking.hostName = "Frank";

  mySystem.hardware = {
    laptop.enable = true;
    fingerprint.enable = true;
    secureBoot.enable = true;
    spacemouse.enable = true;
  };

  # Kernel 6.18.57+ autoloads tiny_power_button alongside button on PNP0C0C:00.
  # tiny_power_button sends SIGRTMIN+4 (poweroff) straight to PID 1 on any press,
  # overriding logind's HandlePowerKey = "suspend" (nixpkgs#577729).
  boot.blacklistedKernelModules = [ "tiny_power_button" ];

  hardware.cpu.amd.updateMicrocode = true;

  # ~8 GB on 64 GB RAM. Keeps kernel memory management healthy without wasting space.
  zramSwap.memoryPercent = 12;
}
