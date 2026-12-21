{ cfg, lib }:

let
  # Omit unset options so the CLI can apply each harness's plugin defaults.
  withoutNulls = lib.filterAttrs (_: value: value != null);
  modeArg = name: settings: "${name}:${builtins.toJSON (withoutNulls settings)}";
in
lib.cli.toCommandLineShellGNU { } {
  sections-dir = map (dir: "${dir}") cfg.sectionsDirs;
  render-dir = cfg.renderDir;
  sync = cfg.syncOnActivation;
  mode = lib.mapAttrsToList modeArg (withoutNulls cfg.modes);

  codex-dir = cfg.codexDir;
  codex-marketplace-home = cfg.codexMarketplaceHome;
  claude-dir = cfg.claudeDir;
  claude-marketplace-dir = cfg.claudeMarketplaceDir;
  opencode-dir = cfg.opencodeDir;
}
