{ pkgs, agentbld }:

let
  output = import ../../examples/nix/build.nix { inherit pkgs agentbld; };
  raw = agentbld.lib.build {
    inherit pkgs;
    spec = {
      sections_dirs = [ ../../examples/input-sections ];
      modes.opencode = { };
    };
  };
in
pkgs.runCommand "agentbld-library" { } ''
  test -s ${output}/codex/plugin-skillset/Code_DesignPlan/SKILL.md
  test -s ${output}/claude/CLAUDE.md
  test -s ${output}/opencode/AGENTS.md
  test ! -e ${output}/latest
  test ! -e ${output}/config.json
  test -s ${raw}/opencode/AGENTS.md
  test ! -e ${raw}/codex
  touch "$out"
''
