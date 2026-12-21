{ lib }:

let
  inherit (lib) types;

  optionalSetting = type: description: lib.mkOption {
    type = types.nullOr type;
    default = null;
    inherit description;
  };

  common = {
    agents = optionalSetting types.bool "Include instructions and resources.";
    skills = optionalSetting types.bool "Include standalone skills.";
  };

  marketplace = {
    plugin = optionalSetting (types.enum [ "skills" "full" ])
      "Package skills alone or with agent guidance.";
    plugin_name = optionalSetting (types.strMatching "[a-z0-9][a-z0-9_-]*")
      "Name of the generated plugin.";
  };

  native = {
    plugins = optionalSetting types.bool "Include native OpenCode plugins.";
  };

  mode = name: extra:
    let
      options = lib.mergeAttrsList [ common extra ];
    in
    optionalSetting (types.submodule { inherit options; })
      "Select ${name}. Set to {} for its default settings. With no modes selected the CLI uses Codex.";
in
{
  codex = mode "Codex" marketplace;
  claude = mode "Claude Code" marketplace;
  opencode = mode "OpenCode" native;
}
