# Declarative RustDesk client configuration for a self-hosted server.

{ config
, lib
, pkgs
, ...
}:

let
  cfg = config.myHome.rustdesk;

  configureRustDesk = pkgs.writeShellApplication {
    name = "configure-rustdesk";
    runtimeInputs = [ pkgs.python3 ];
    text = ''
      exec python3 - "${cfg.server}" "${cfg.relayServer}" "${cfg.publicKeyFile}" <<'PY'
      import json
      import os
      import pathlib
      import stat
      import sys
      import tempfile

      server, relay_server, public_key_file = sys.argv[1:]
      public_key_path = pathlib.Path(public_key_file)
      if not public_key_path.is_file():
          print(f"configure-rustdesk: public key not found: {public_key_path}", file=sys.stderr)
          sys.exit(1)

      public_key = public_key_path.read_text().strip()
      if not public_key:
          print(f"configure-rustdesk: public key is empty: {public_key_path}", file=sys.stderr)
          sys.exit(1)

      config_dir = pathlib.Path.home() / ".config" / "rustdesk"
      config_path = config_dir / "RustDesk2.toml"
      config_dir.mkdir(mode=0o700, parents=True, exist_ok=True)

      original = config_path.read_text() if config_path.exists() else ""
      lines = original.splitlines()
      managed_options = {"custom-rendezvous-server", "relay-server", "key"}
      retained = []
      section = None

      for line in lines:
          stripped = line.strip()
          if stripped.startswith("[") and stripped.endswith("]"):
              section = stripped

          key = stripped.split("=", 1)[0].strip() if "=" in stripped else None
          if section is None and key == "rendezvous_server":
              continue
          if section == "[options]" and key in managed_options:
              continue
          retained.append(line)

      retained.insert(0, f"rendezvous_server = {json.dumps(server)}")

      try:
          options_index = next(
              index for index, line in enumerate(retained) if line.strip() == "[options]"
          )
      except StopIteration:
          if retained and retained[-1] != "":
              retained.append("")
          retained.append("[options]")
          options_index = len(retained) - 1

      option_lines = [
          f"custom-rendezvous-server = {json.dumps(server)}",
          f"relay-server = {json.dumps(relay_server)}",
          f"key = {json.dumps(public_key)}",
      ]
      retained[options_index + 1:options_index + 1] = option_lines
      updated = "\n".join(retained).rstrip() + "\n"

      if updated != original:
          fd, temporary_name = tempfile.mkstemp(dir=config_dir, prefix=".RustDesk2.toml.")
          try:
              with os.fdopen(fd, "w") as temporary_file:
                  temporary_file.write(updated)
              os.chmod(temporary_name, stat.S_IRUSR | stat.S_IWUSR)
              os.replace(temporary_name, config_path)
          finally:
              if os.path.exists(temporary_name):
                  os.unlink(temporary_name)
      PY
    '';
  };

  rustdeskConfigured = pkgs.symlinkJoin {
    name = "rustdesk-configured-${cfg.package.version}";
    paths = [ cfg.package ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/rustdesk \
        --run ${lib.escapeShellArg "${configureRustDesk}/bin/configure-rustdesk"}
    '';
  };
in
{
  options.myHome.rustdesk = {
    enable = lib.mkEnableOption "RustDesk configured for a self-hosted server";

    package = lib.mkPackageOption pkgs "rustdesk-flutter" { };

    server = lib.mkOption {
      type = lib.types.str;
      example = "rustdesk.example.com";
      description = "RustDesk rendezvous/ID server hostname or address.";
    };

    relayServer = lib.mkOption {
      type = lib.types.str;
      default = cfg.server;
      defaultText = lib.literalExpression "config.myHome.rustdesk.server";
      description = "RustDesk relay server hostname or address.";
    };

    publicKeyFile = lib.mkOption {
      type = lib.types.str;
      description = "Runtime path containing the custom RustDesk server public key.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ rustdeskConfigured ];

    # Seed or update the writable config on rebuild. The wrapper repeats this
    # immediately before launch in case RustDesk rewrote its own config.
    home.activation.configureRustDesk = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [[ -r ${lib.escapeShellArg cfg.publicKeyFile} ]]; then
        run ${configureRustDesk}/bin/configure-rustdesk
      else
        verboseEcho "RustDesk public key is not available yet; it will be configured on launch"
      fi
    '';
  };
}
