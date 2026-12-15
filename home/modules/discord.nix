{ pkgs, ... }:
let
  # Workaround for Discord 1.0.171 in nixpkgs missing disableUpdater/localModulesRoot
  # in resources/build_info.json ("Cannot find module 'discord_desktop_core'").
  discordUnwrappedFixed = pkgs.discord.passthru.unwrappedDiscord.overrideAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      ${pkgs.jq}/bin/jq '. + { disableUpdater: true, localModulesRoot: "'"$out"'/opt/Discord/modules" }' \
        "$out/opt/Discord/resources/build_info.json" > "$out/opt/Discord/resources/build_info.json.tmp"
      mv "$out/opt/Discord/resources/build_info.json.tmp" "$out/opt/Discord/resources/build_info.json"
    '';
  });

  discordFixed = pkgs.buildFHSEnv (
    pkgs.discord.passthru.args
    // {
      runScript = "${discordUnwrappedFixed}/bin/Discord";
    }
  );
in
{
  home.packages = [
    discordFixed
  ];
}
