{ config, lib, pkgs, ... }:

let
  inherit (lib) mkOption types;
  validName = name: builtins.match "[A-Za-z0-9][A-Za-z0-9_-]*" name != null;

  named = type: types.addCheck (types.attrsOf type)
    (entries: lib.all validName (builtins.attrNames entries));

  configuration = types.submodule (import ./configuration.nix {
    inherit lib;
    inherit (config.xdg) stateHome;
  });
in
{
  options.programs.agentbld = {
    enable = lib.mkEnableOption "agentbld";

    package = mkOption {
      type = types.package;
      default = pkgs.callPackage ../package.nix { };
      defaultText = lib.literalExpression "pkgs.callPackage ../package.nix { }";
      description = "The agentbld package to install and run during activation.";
    };

    configurations = mkOption {
      type = named configuration;
      default = { };
      description = "Named agentbld render commands to run on activation.";
    };

    profiles = mkOption {
      type = named (types.attrsOf (pkgs.formats.json { }).type);
      default = { };
      example.default = {
        modes = [ "codex" ];
        codex_dir = "~/.codex-work";
      };
      description = "Saved CLI settings for agentbld sync <number> --profile <name>.";
    };
  };
}
