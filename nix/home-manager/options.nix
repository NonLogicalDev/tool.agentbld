{ lib, pkgs, ... }:

let
  inherit (lib) mkOption types;
  named = type: types.addCheck (types.attrsOf type)
    (entries: lib.all (name: builtins.match "[A-Za-z0-9][A-Za-z0-9_-]*" name != null)
      (builtins.attrNames entries));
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
      type = named (types.submodule (import ./configuration.nix { inherit lib named; }));
      default = { };
      description = "Source sections and their named profiles.";
    };

    activations = mkOption {
      type = types.listOf (types.submodule ./activation.nix);
      default = [ ];
      description = "Configuration and profile pairs to run in order on Home Manager activation.";
    };
  };
}
