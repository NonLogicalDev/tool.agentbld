{ lib, configurations, homeDirectory, stateHome }:

let
  agentbld = import ../lib { inherit lib; };

  expand = path:
    if path != null && lib.hasPrefix "~/" path
    then "${homeDirectory}/${lib.removePrefix "~/" path}"
    else path;

  resolve = configName: configuration: profileName: profile:
    let
      root = "${stateHome}/agentbld";
      history = if configName == "default" && profileName == "default"
        then root
        else "${root}/.configurations/${configName}/${profileName}";

      spec = agentbld.mkSpec {
        inherit (configuration) sectionsDirs;
        inherit (profile) modes;
      };

      paths = lib.filterAttrs (_: value: value != null) {
        render_dir = if profile.renderDir == null then history else expand profile.renderDir;
        codex_dir = expand profile.codexDir;
        codex_marketplace_home = expand profile.codexMarketplaceHome;
        claude_dir = expand profile.claudeDir;
        claude_marketplace_dir = expand profile.claudeMarketplaceDir;
        opencode_dir = expand profile.opencodeDir;
      };
    in
    {
      inherit spec paths;
      inherit (profile) cliProfile;
      replay = lib.mergeAttrsList [
        paths
        { modes = if spec.modes == { } then [ "codex" ] else builtins.attrNames spec.modes; }
      ];
    };
in
lib.mapAttrs (name: configuration:
  lib.mapAttrs (resolve name configuration) configuration.profiles
) configurations
