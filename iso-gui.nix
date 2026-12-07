{ lib, modulesPath, pkgs, ... }:

{
  imports = [
    ./iso-common.nix
    ./installer/calamares.nix
    (modulesPath + "/installer/cd-dvd/installation-cd-graphical-calamares-plasma6.nix")
  ];

  image.baseName = lib.mkForce "wnix-graphical-${pkgs.stdenv.hostPlatform.system}";
  isoImage = {
    configurationName = "(Graphical)";
    squashfsCompression = "zstd -Xcompression-level 15";
  };

  specialisation.minimal = {
    inheritParentConfig = false;
    configuration = {
      imports = [
        ./iso-common.nix
        (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix")
      ];
      isoImage.configurationName = "(Minimal shell)";
    };
  };
}
