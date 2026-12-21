{ lib, ... }:

{
  options = {
    configuration = lib.mkOption {
      type = lib.types.str;
      description = "Source configuration to activate.";
    };

    profile = lib.mkOption {
      type = lib.types.str;
      default = "default";
      description = "Profile within the selected configuration.";
    };

    sync = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Sync the result immediately. Set to false to render a preview.";
    };
  };
}
