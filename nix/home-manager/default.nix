{ config, lib, ... }:

let
  cfg = config.programs.agentbld;

  renderArgs = import ./render-args.nix { inherit cfg lib; };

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

    assertions = [
      {
        assertion = cfg.syncOnActivation -> cfg.sectionsDirs != [ ];
        message = "Set programs.agentbld.sectionsDirs before enabling syncOnActivation.";
      }
    ];

    home.activation.agentbld = lib.mkIf (cfg.sectionsDirs != [ ])
      (lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        run ${lib.getExe cfg.package} render ${renderArgs}
      '');
  };
}
