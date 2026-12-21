{ lib, stateHome }:
{ name, ... }:

let
  inherit (lib) mkOption types;
  absolutePath = types.strMatching "/.*";

  directory = flag: mkOption {
    type = types.nullOr absolutePath;
    default = null;
    description = "Absolute path for --${flag}. Leave unset to use the CLI default.";
  };
in
{
  options = {
    sectionsDirs = mkOption {
      type = types.nonEmptyListOf types.path;
      example = lib.literalExpression ''[ ./sections "/home/alice/work/sections" ]'';
      description = ''
        Render these section directories in order. Later directories take precedence.
        Nix paths enter the store. Absolute strings refer to directories on the machine.
      '';
    };

    renderDir = mkOption {
      type = types.nullOr absolutePath;
      default = if name == "default" then null else "${stateHome}/agentbld/.configurations/${name}";
      defaultText = "The CLI default for `default`, or a separate directory per named configuration.";
      description = "Generation directory. Null selects the CLI's usual state directory.";
    };

    modes = import ./modes.nix { inherit lib; };
    syncOnActivation = lib.mkEnableOption "syncing this generation immediately after rendering";

    codexDir = directory "codex-dir";
    codexMarketplaceHome = directory "codex-marketplace-home";
    claudeDir = directory "claude-dir";
    claudeMarketplaceDir = directory "claude-marketplace-dir";
    opencodeDir = directory "opencode-dir";
  };
}
