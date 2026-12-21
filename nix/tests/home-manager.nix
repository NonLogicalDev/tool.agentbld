{ pkgs, home-manager, module, package }:

let
  configureWith = imports: settings: (home-manager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [
      module
      {
        inherit imports;
        home = {
          username = "alice";
          homeDirectory = "/home/alice";
          stateVersion = "25.11";
        };
        programs.agentbld = settings;
      }
    ];
  }).config;

  configure = configureWith [ ];
  disabled = configure { };
  cli = configure { enable = true; };
  example = (import ../../examples/nix/home.nix).programs.agentbld;
  preview = configure example;
  definitions = configure { inherit (example) enable configurations; };

  implicit = configure {
    enable = true;
    configurations.default = {
      sectionsDirs = [ ../../examples/input-sections ];
      profiles.work.modes.claude = { };
    };
    activations = [ { configuration = "default"; } ];
  };

  extra = pkgs.runCommand "extra-sections" { } ''
    mkdir -p "$out/99-extra/AGENTS.md.d"
    echo 'Extra scope' > "$out/99-extra/AGENTS.md.d/40-working-agreement.md"
  '';

  personal = { programs.agentbld.configurations = example.configurations; };
  work = { lib, ... }: {
    programs.agentbld.configurations.default.sectionsDirs = lib.mkAfter [ "${extra}" ];
  };

  company = { lib, ... }: {
    programs.agentbld.configurations.default.sectionsDirs = lib.mkOrder 1200 [ "/company" ];
  };
  team = { lib, ... }: {
    programs.agentbld.configurations.default.sectionsDirs = lib.mkOrder 1400 [ "/team" ];
  };

  sources = imports: (configureWith imports { enable = true; }).programs.agentbld.configurations.default.sectionsDirs;
  expected = [ ../../examples/input-sections "${extra}" ];

  sync = configureWith [ personal work ] {
    enable = true;
    configurations.unused.sectionsDirs = [ "/unused" ];
    activations = [
      { configuration = "default"; }
      { configuration = "default"; profile = "work"; }
    ];
  };

  activation = cfg: pkgs.writeText "activate-agentbld" cfg.home.activation.agentbld.data;
  profile = name: sync.xdg.configFile."agentbld/${name}.json".source;
in
assert sources [ team personal company ] == [ ../../examples/input-sections "/company" "/team" ];
assert sources [ personal work ] == expected;
assert sources [ work personal ] == expected;
assert (builtins.fromJSON preview.xdg.configFile."agentbld/default.json".text).render_dir == "/home/alice/.local/state/agentbld";
assert pkgs.lib.hasInfix "--render-dir=/home/alice/.local/state/agentbld" implicit.home.activation.agentbld.data;
assert !(disabled.home.activation ? agentbld);
assert !(builtins.elem package disabled.home.packages);
assert builtins.elem package cli.home.packages;
assert !(cli.home.activation ? agentbld);
assert !(definitions.home.activation ? agentbld);
assert !(sync.xdg.configFile ? "agentbld/unused.json");
pkgs.runCommand "agentbld-home-manager" { } ''
  source ${home-manager}/lib/bash/home-manager.sh
  export HOME="$(pwd -P)/test home"
  export XDG_CONFIG_HOME="$HOME/.config"
  export XDG_STATE_HOME="$HOME/.local/state"
  mkdir -p "$XDG_CONFIG_HOME/agentbld"
  state="$XDG_STATE_HOME/agentbld"
  workState="$state/.configurations/default/work"

  # Substitute the sandbox home for the fixture's declared home.
  activate() {
    sed "s|/home/alice|$HOME|g" "$1" > ./activate.sh
    source ./activate.sh
  }

  DRY_RUN=1
  activate ${activation sync}
  unset DRY_RUN
  test ! -e "$XDG_STATE_HOME"

  activate ${activation preview}
  grep -q "^## Team workflow" "$state/latest/codex/AGENTS.md"
  test -s "$state/latest/opencode/AGENTS.md"
  test ! -e "$state/latest/claude"
  test -s "$workState/latest/claude/CLAUDE.md"
  test ! -e "$workState/latest/opencode"
  test ! -e "$HOME/.codex"
  test ! -e "$HOME/.codex-work"

  activate ${activation sync}
  grep -q "Extra scope" "$HOME/.codex/AGENTS.md"
  grep -q "Extra scope" "$HOME/.codex-work/AGENTS.md"
  if grep -q "^## Team workflow" "$HOME/.codex/AGENTS.md"; then exit 1; fi
  test -s "$HOME/.claude-work/CLAUDE.md"
  test -s "$XDG_CONFIG_HOME/opencode/AGENTS.md"
  test -d "$HOME/.agents/plugins/demo"
  test -s "$HOME/.codex/skills/Code_DesignPlan/SKILL.md"
  test ! -e "$HOME/.codex-work/skills/Code_DesignPlan"

  latest=$(readlink "$workState/latest")
  activate ${activation sync}
  test "$(readlink "$workState/latest")" = "$latest"

  sed "s|/home/alice|$HOME|g" ${profile "work"} > "$XDG_CONFIG_HOME/agentbld/work.json"
  ${package}/bin/agentbld sync 1 --profile work
  test -s "$HOME/.claude-work/CLAUDE.md"
  if grep -q "Extra scope" "$HOME/.claude-work/CLAUDE.md"; then exit 1; fi
  grep -q "Extra scope" "$HOME/.codex/AGENTS.md"
  touch "$out"
''
