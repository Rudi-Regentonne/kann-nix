# Users and SOPS secrets configuration.

{ config, pkgs, ... }:

{
  # The yescrypt hash lives in secrets/secrets.yaml. Two age keys can open it:
  # ~/.config/sops/age/keys.txt for editing, and /persist/sops/age/keys.txt so
  # activation can decrypt without that file. The machine key is not in git.
  sops = {
    defaultSopsFile = ../../secrets/secrets.yaml;
    defaultSopsFormat = "yaml";
    age.keyFile = "/persist/sops/age/keys.txt";
    secrets.qajus-password.neededForUsers = true;
    secrets.rustdesk-pub = {
      owner = "qajus";
      mode = "0400";
    };
  };

  # mutableUsers is off because / is tmpfs. `passwd` would vanish on reboot.
  # The hash file is the password. Sudo still asks for it. Fingerprint is an
  # alternative, not a bypass.
  users.mutableUsers = false;
  users.users.root.hashedPassword = "!";
  users.users.qajus = {
    isNormalUser = true;
    uid = 1000;
    group = "users";
    description = "qajus";
    shell = pkgs.zsh;
    hashedPasswordFile = config.sops.secrets.qajus-password.path;
    extraGroups = [
      "wheel"
      "networkmanager"
      "karsten"
      "video"
      "audio"
      "input"
      "render"
      "dialout"
    ];
  };
}
