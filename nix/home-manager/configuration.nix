{ lib, named }:

{
  config.profiles.default = { };

  options = {
    sectionsDirs = lib.mkOption {
      type = lib.types.nonEmptyListOf lib.types.path;
      example = lib.literalExpression ''[ ./sections "/home/alice/work/sections" ]'';
      description = "Shared source directories in order of increasing precedence.";
    };

    profiles = lib.mkOption {
      type = named (lib.types.submodule ./profile.nix);
      description = "Render modes and destinations for this configuration.";
    };
  };
}
