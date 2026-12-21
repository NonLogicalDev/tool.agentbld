# Add this file and agentbld.homeModules.default to your Home Manager modules.
{
  programs.agentbld = {
    enable = true;

    # Each configuration runs agentbld render on activation.
    configurations.default = {
      sectionsDirs = [ ../input-sections ];
      modes = {
        codex = {
          plugin = "skills";
          plugin_name = "demo";
        };
        claude = { };
        opencode.plugins = false;
      };
    };

    configurations.review = {
      sectionsDirs = [ ../input-sections ];
      modes.codex.skills = false;
    };

    # Select either profile explicitly with agentbld sync <number> --profile <name>.
    profiles.default.modes = [ "opencode" ];
    profiles.work = {
      modes = [ "claude" ];
      claude_dir = "~/.claude-work";
    };
  };
}
