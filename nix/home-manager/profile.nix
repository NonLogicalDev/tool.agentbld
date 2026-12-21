{ lib, ... }:

let
  inherit (lib) mkOption types;
  directory = flag: mkOption {
    type = types.nullOr (types.strMatching "(/|~/).*");
    default = null;
    description = "Path for --${flag}. Leave unset to use the CLI default.";
  };
in
{
  options = {
    modes = import ./modes.nix { inherit lib; };

    renderDir = directory "render-dir";
    codexDir = directory "codex-dir";
    codexMarketplaceHome = directory "codex-marketplace-home";
    claudeDir = directory "claude-dir";
    claudeMarketplaceDir = directory "claude-marketplace-dir";
    opencodeDir = directory "opencode-dir";

    cliProfile = mkOption {
      type = types.nullOr (types.strMatching "[A-Za-z0-9][A-Za-z0-9_-]*");
      default = null;
      description = "Optional global name for replay with agentbld sync <number> --profile <name>.";
    };
  };
}
