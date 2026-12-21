# Use with pkgs and the agentbld flake input. Home Manager is optional.
{ pkgs, agentbld }:

agentbld.lib.build {
  inherit pkgs;
  spec = agentbld.lib.mkSpec {
    sectionsDirs = [ ../input-sections ];
    modes = {
      codex.plugin = "skills";
      claude = { };
      opencode.plugins = false;
    };
  };
}
