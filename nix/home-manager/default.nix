{ config, lib, ... }:

let
  cfg = config.programs.agentbld;

  render = configuration:
    let
      args = import ./render-args.nix { inherit lib; cfg = configuration; };
    in
    "run ${lib.getExe cfg.package} render ${args}";

  profileFile = name: profile:
    lib.nameValuePair "agentbld/${name}.json" {
      text = builtins.toJSON profile;
    };
in
{
  imports = [ ./options.nix ];

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];
    xdg.configFile = lib.mapAttrs' profileFile cfg.profiles;

    home.activation.agentbld = lib.mkIf (cfg.configurations != { })
      (lib.hm.dag.entryAfter [ "linkGeneration" ]
        (lib.concatMapStringsSep "\n" render (lib.attrValues cfg.configurations)));
  };
}
