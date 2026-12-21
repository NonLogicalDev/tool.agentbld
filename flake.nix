{
  description = "Render and sync layered agent configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";
  };

  outputs = inputs@{ self, nixpkgs, flake-parts, home-manager, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = nixpkgs.lib.systems.flakeExposed;

      flake.lib = import ./nix/lib { inherit (nixpkgs) lib; };

      flake.homeModules = {
        agentbld = { lib, pkgs, ... }: {
          imports = [ ./nix/home-manager ];
          programs.agentbld.package = lib.mkDefault self.packages.${pkgs.stdenv.hostPlatform.system}.agentbld;
        };
        default = self.homeModules.agentbld;
      };

      perSystem = { config, pkgs, ... }: {
        packages.agentbld = pkgs.callPackage ./nix/package.nix {
          revision = self.rev or (self.dirtyRev or null);
        };
        packages.default = config.packages.agentbld;

        checks.library = import ./nix/tests/library.nix {
          inherit pkgs;
          agentbld = self;
        };

        checks.home-manager = import ./nix/tests/home-manager.nix {
          inherit pkgs home-manager;
          module = self.homeModules.default;
          package = config.packages.agentbld;
        };
      };
    };
}
