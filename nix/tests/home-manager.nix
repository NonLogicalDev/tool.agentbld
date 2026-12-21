{ pkgs, home-manager, module, package }:

let
  configure = settings: (home-manager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [
      module
      {
        home = {
          username = "alice";
          homeDirectory = "/home/alice";
          stateVersion = "25.11";
        };
        programs.agentbld = settings;
      }
    ];
  }).config;

  disabled = configure { };
  cli = configure { enable = true; };
  example = (import ../../examples/nix/home.nix).programs.agentbld;
  preview = configure example;

  extra = pkgs.runCommand "extra-sections" { } ''
    mkdir -p "$out/99-extra/AGENTS.md.d"
    echo 'Extra scope' > "$out/99-extra/AGENTS.md.d/99-extra.md"
  '';

  sync = configure (pkgs.lib.mergeAttrsList [
    example
    {
      sectionsDirs = pkgs.lib.concatLists [ example.sectionsDirs [ "${extra}" ] ];
      syncOnActivation = true;
    }
  ]);

  activate = cfg: cfg.home.activation.agentbld.data;
in
assert !(disabled.home.activation ? agentbld);
assert !(builtins.elem package disabled.home.packages);
assert builtins.elem package cli.home.packages;
assert !(cli.home.activation ? agentbld);
pkgs.runCommand "agentbld-home-manager" { } ''
  source ${home-manager}/lib/bash/home-manager.sh
  export HOME="$(pwd -P)/test home"
  mkdir -p "$HOME"
  export XDG_CONFIG_HOME="$HOME/.config"
  export XDG_STATE_HOME="$HOME/.local/state"
  state="$XDG_STATE_HOME/agentbld"

  DRY_RUN=1
  ${activate sync}
  unset DRY_RUN
  test ! -e "$state"

  ${activate preview}
  test -s "$state/latest/codex/AGENTS.md"
  test -s "$state/latest/claude/CLAUDE.md"
  test -s "$state/latest/opencode/AGENTS.md"
  test ! -e "$HOME/.codex"
  test ! -e "$HOME/.claude"
  test ! -e "$XDG_CONFIG_HOME/opencode"

  ${activate sync}
  grep -q "Extra scope" "$HOME/.codex/AGENTS.md"
  test -s "$HOME/.claude/CLAUDE.md"
  test -s "$XDG_CONFIG_HOME/opencode/AGENTS.md"
  test -d "$HOME/.agents/plugins/demo"
  test ! -e "$HOME/.codex/skills/Code_DesignPlan"
  latest=$(readlink "$state/latest")
  ${activate sync}
  test "$(readlink "$state/latest")" = "$latest"

  mkdir -p "$XDG_CONFIG_HOME/agentbld"
  ln -s ${sync.xdg.configFile."agentbld/work.json".source} "$XDG_CONFIG_HOME/agentbld/work.json"
  ${package}/bin/agentbld sync 2 --profile work
  test -s "$HOME/.claude-work/CLAUDE.md"
  touch "$out"
''
