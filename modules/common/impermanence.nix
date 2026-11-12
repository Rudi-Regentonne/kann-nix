# Impermanence (/persist) and Btrfs maintenance.

{ ... }:

{
  fileSystems."/persist".neededForBoot = true;
  fileSystems."/nix".neededForBoot = true;

  # Cache is junk. Home is not.
  fileSystems."/home/qajus/.cache" = {
    device = "tmpfs";
    fsType = "tmpfs";
    neededForBoot = false;
    options = [
      "size=8G"
      "mode=0700"
      "uid=1000"
      "gid=100"
      "nosuid"
      "nodev"
    ];
  };

  environment.persistence."/persist" = {
    hideMounts = true;
    directories = [
      "/var/log"
      "/etc/NetworkManager/system-connections"
      "/var/lib/NetworkManager"
      "/var/lib/greetd"
      "/var/lib/regreet"
      "/var/lib/containers"
      "/var/lib/nixos"
      "/var/lib/systemd/timers"
    ];
    files = [
      "/etc/machine-id"
      "/etc/ssh/ssh_host_ed25519_key"
      "/etc/ssh/ssh_host_ed25519_key.pub"
      "/etc/ssh/ssh_host_rsa_key"
      "/etc/ssh/ssh_host_rsa_key.pub"
    ];
  };

  services.btrfs.autoScrub = {
    enable = true;
    fileSystems = [
      "/home"
      "/nix"
      "/persist"
    ];
    interval = "monthly";
  };
}
