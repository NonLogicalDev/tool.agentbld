# Add this file and agentbld.homeModules.default to your Home Manager modules.
{
  programs.agentbld = {
    enable = true;

    configurations.default = {
      sectionsDirs = [ ../input-sections ];

      profiles.default = {
        modes.codex = { };
        modes.opencode.plugins = false;
        cliProfile = "default";
      };

      profiles.work = {
        modes.codex.plugin = "skills";
        modes.codex.plugin_name = "demo";
        modes.claude = { };
        codexDir = "~/.codex-work";
        claudeDir = "~/.claude-work";
        cliProfile = "work";
      };
    };

    # Preview both profiles. Remove sync = false to deploy a profile.
    activations = [
      { configuration = "default"; sync = false; }
      { configuration = "default"; profile = "work"; sync = false; }
    ];
  };
}
