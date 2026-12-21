{ lib, pkgs, ... }:

let
  inherit (lib) mkOption types;

  directory = flag: mkOption {
    type = types.nullOr (types.strMatching "/.*");
    default = null;
    description = "Absolute path for --${flag}. Leave unset to use the CLI default.";
  };

  validProfileName = name: builtins.match "[A-Za-z0-9][A-Za-z0-9_-]*" name != null;
  profileType = types.attrsOf (pkgs.formats.json { }).type;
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

    sectionsDirs = mkOption {
      type = types.listOf types.path;
      default = [ ];
      example = lib.literalExpression ''[ ./sections "/home/alice/work/sections" ]'';
      description = ''
        Render these section directories in order on activation. Later directories take precedence.
        Nix paths enter the store. Absolute strings refer to directories on the machine.
        Leave empty to install the CLI without rendering.
      '';
    };

    syncOnActivation = lib.mkEnableOption "syncing the rendered generation on activation";
    modes = import ./modes.nix { inherit lib; };

    renderDir = directory "render-dir";
    codexDir = directory "codex-dir";
    codexMarketplaceHome = directory "codex-marketplace-home";
    claudeDir = directory "claude-dir";
    claudeMarketplaceDir = directory "claude-marketplace-dir";
    opencodeDir = directory "opencode-dir";

    profiles = mkOption {
      type = types.addCheck (types.attrsOf profileType)
        (profiles: lib.all validProfileName (builtins.attrNames profiles));
      default = { };
      example.work = {
        modes = [ "codex" ];
        codex_dir = "~/.codex-work";
      };
      description = "Named JSON profiles for agentbld sync <number> --profile <name>.";
    };
  };
}
