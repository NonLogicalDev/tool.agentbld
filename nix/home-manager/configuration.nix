{ lib, named }:

{
  config.profiles.default = { };

  options = {
    sectionsDirs = lib.mkOption {
      type = lib.types.nonEmptyListOf lib.types.path;
      example = lib.literalExpression ''[ ./sections "/home/alice/work/sections" ]'';
      description = ''
        Source directories shared by all profiles in this configuration.
        Later directories take precedence. Use `lib.mkAfter` to append work sections
        from another Home Manager module.
      '';
    };

    profiles = lib.mkOption {
      type = named (lib.types.submodule ./profile.nix);
      description = "Render modes and destinations for this configuration.";
    };
  };
}
