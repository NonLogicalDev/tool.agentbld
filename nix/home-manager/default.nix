{ config, lib, ... }:

let
  cfg = config.programs.agentbld;
  profiles = import ./profiles.nix {
    inherit lib;
    inherit (cfg) configurations;
    inherit (config.home) homeDirectory;
    inherit (config.xdg) stateHome;
  };

  activate = { configuration, profile, sync }:
    let
      selected = profiles.${configuration}.${profile} or
        (throw "Unknown agentbld profile: configurations.${configuration}.profiles.${profile}");
      args = import ./render-args.nix { inherit lib selected sync; };
    in
    "run ${lib.getExe cfg.package} render ${args}";

  exported = lib.filter (p: p.cliProfile != null)
    (lib.concatMap lib.attrValues (lib.attrValues profiles));
in
{
  imports = [ ./options.nix ];

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];

    assertions = [
      {
        assertion = lib.allUnique (map (p: p.cliProfile) exported);
        message = "Each exported agentbld cliProfile must have a unique name.";
      }
    ];

    xdg.configFile = builtins.listToAttrs (map (p:
      lib.nameValuePair "agentbld/${p.cliProfile}.json" { text = builtins.toJSON p.replay; }
    ) exported);

    home.activation.agentbld = lib.mkIf (cfg.activations != [ ])
      (lib.hm.dag.entryAfter [ "linkGeneration" ]
        (lib.concatMapStringsSep "\n" activate cfg.activations));
  };
}
