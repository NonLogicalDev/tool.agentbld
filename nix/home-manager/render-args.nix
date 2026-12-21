{ lib, selected, sync }:

let
  modeArg = name: settings: "${name}:${builtins.toJSON settings}";
  pathFlag = name: value: lib.nameValuePair (lib.replaceStrings [ "_" ] [ "-" ] name) value;
in
lib.cli.toCommandLineShellGNU { } (lib.mergeAttrsList [
  (lib.mapAttrs' pathFlag selected.paths)
  {
    inherit sync;
    sections-dir = selected.spec.sections_dirs;
    mode = lib.mapAttrsToList modeArg selected.spec.modes;
  }
])
