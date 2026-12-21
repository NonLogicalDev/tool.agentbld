# Add this file and agentbld.homeModules.default to your Home Manager modules.
{
  programs.agentbld = {
    enable = true;
    sectionsDirs = [ ../input-sections ];

    # Preview the generation first. Set this to true to update the selected tools.
    syncOnActivation = false;

    modes = {
      codex = {
        plugin = "skills";
        plugin_name = "demo";
      };
      claude = { };
      opencode.plugins = false;
    };

    # Use with agentbld sync <number> --profile work.
    profiles.work = {
      modes = [ "claude" ];
      claude_dir = "~/.claude-work";
    };
  };
}
