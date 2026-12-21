{ lib }:

let
  withoutNulls = lib.filterAttrs (_: value: value != null);

  # Leave unset options to the harness so plugin defaults still apply.
  mkSpec = { sectionsDirs, modes ? { } }: {
    sections_dirs = map (dir: "${dir}") sectionsDirs;
    modes = lib.mapAttrs (_: withoutNulls) (withoutNulls modes);
  };

  build = {
    pkgs,
    spec,
    name ? "agentbld",
    package ? pkgs.callPackage ../package.nix { },
  }:
    let
      input = pkgs.writeText "agentbld-spec.json" (builtins.toJSON spec);
    in
    pkgs.runCommand name { } ''
      ${lib.getExe package} build --spec ${input} --output "$out"
    '';
in
{
  inherit mkSpec build;
}
