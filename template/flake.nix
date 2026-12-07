#################
### flake.nix ###
#################

{
  description = "wnix (doubleunix), a Root Enterprise derivative of NixOS";

  inputs = {

    nixpkgs.url  = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  outputs = { self, nixpkgs, home-manager, ... }:

  let

    wnix = nixpkgs.lib.nixosSystem {
      modules = [
        ./hardware-configuration.nix
        ./boot.nix
        ./distribution.nix
        ./configuration.nix
        ./choices.nix
        ./selections.nix
        home-manager.nixosModules.home-manager
        {
          nixpkgs.overlays = [
            (import ./root-enterprise)
            (import ./overlay)
          ];
          nixpkgs.config.allowUnfree = true;
          nix.registry.wnix.flake = self;
        }
      ];
    };

  in {

    nixosConfigurations.wnix = wnix;
    legacyPackages.${wnix.pkgs.stdenv.hostPlatform.system} = wnix.pkgs;

  };
}
