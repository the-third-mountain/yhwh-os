#################
### flake.nix ###
#################

{
  description = "The ιχ Operating System";

  inputs = {

    nixpkgs.url  = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  outputs = { self, nixpkgs, home-manager, ... }:

  let

    ix = nixpkgs.lib.nixosSystem {
      modules = [
        ./hardware-configuration.nix
        ./boot.nix
        ./distribution.nix
        ./configuration.nix
        home-manager.nixosModules.home-manager
        {
          nixpkgs.overlays = [
            (import ./root-enterprise)
            (import ./overlay)
          ];
          nixpkgs.config.allowUnfree = true;
          nix.registry.ix.flake = self;
        }
      ];
    };

  in {

    nixosConfigurations.ix = ix;
    legacyPackages.${ix.pkgs.stdenv.hostPlatform.system} = ix.pkgs;

  };
}
