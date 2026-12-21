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
  profilesOnly = configure { inherit (example) enable profiles; };
  default = example.configurations.default;

  extra = pkgs.runCommand "extra-sections" { } ''
    mkdir -p "$out/99-extra/AGENTS.md.d"
    echo 'Extra scope' > "$out/99-extra/AGENTS.md.d/99-extra.md"
  '';

  sync = configure {
    enable = true;
    configurations.review = example.configurations.review;
    configurations.default = pkgs.lib.mergeAttrsList [
      default
      {
        sectionsDirs = pkgs.lib.concatLists [ default.sectionsDirs [ "${extra}" ] ];
        syncOnActivation = true;
      }
    ];
  };

  # Run the generated commands inside the build directory.
  activate = cfg: pkgs.writeText "activate-agentbld" cfg.home.activation.agentbld.data;
in
assert !(disabled.home.activation ? agentbld);
assert !(builtins.elem package disabled.home.packages);
assert builtins.elem package cli.home.packages;
assert !(cli.home.activation ? agentbld);
assert !(profilesOnly.home.activation ? agentbld);
assert !(sync.xdg.configFile ? "agentbld/default.json");
pkgs.runCommand "agentbld-home-manager" { } ''
  source ${home-manager}/lib/bash/home-manager.sh
  export HOME="$(pwd -P)/test home"
  mkdir -p "$HOME"
  export XDG_CONFIG_HOME="$HOME/.config"
  export XDG_STATE_HOME="$HOME/.local/state"
  state="$XDG_STATE_HOME/agentbld"

  review="$state/.configurations/review"
  activate() {
    sed "s|/home/alice|$HOME|g" "$1" > ./activate.sh
    source ./activate.sh
  }

  DRY_RUN=1
  activate ${activate sync}
  unset DRY_RUN
  test ! -e "$state"

  activate ${activate preview}
  test -s "$state/latest/codex/AGENTS.md"
  test -s "$state/latest/claude/CLAUDE.md"
  test -s "$state/latest/opencode/AGENTS.md"
  test -s "$review/latest/codex/AGENTS.md"
  test ! -e "$review/latest/claude"
  reviewLatest=$(readlink "$review/latest")
  test ! -e "$HOME/.codex"
  test ! -e "$HOME/.claude"
  test ! -e "$XDG_CONFIG_HOME/opencode"

  activate ${activate sync}
  grep -q "Extra scope" "$HOME/.codex/AGENTS.md"
  test -s "$HOME/.claude/CLAUDE.md"
  test -s "$XDG_CONFIG_HOME/opencode/AGENTS.md"
  test -d "$HOME/.agents/plugins/demo"
  test ! -e "$HOME/.codex/skills/Code_DesignPlan"
  latest=$(readlink "$state/latest")
  activate ${activate sync}
  test "$(readlink "$state/latest")" = "$latest"

  test "$(readlink "$review/latest")" = "$reviewLatest"
  mkdir -p "$XDG_CONFIG_HOME/agentbld"
  ln -s ${profilesOnly.xdg.configFile."agentbld/default.json".source} "$XDG_CONFIG_HOME/agentbld/default.json"
  ${package}/bin/agentbld sync 1 --profile default
  test -s "$XDG_CONFIG_HOME/opencode/AGENTS.md"
  if grep -q "Extra scope" "$XDG_CONFIG_HOME/opencode/AGENTS.md"; then exit 1; fi
  grep -q "Extra scope" "$HOME/.claude/CLAUDE.md"
  ln -s ${profilesOnly.xdg.configFile."agentbld/work.json".source} "$XDG_CONFIG_HOME/agentbld/work.json"
  ${package}/bin/agentbld sync 2 --profile work
  test -s "$HOME/.claude-work/CLAUDE.md"
  touch "$out"
''
