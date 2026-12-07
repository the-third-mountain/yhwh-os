{ lib, modulesPath, pkgs, ... }:

{
  imports = [
    ./iso-common.nix
    (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix")
  ];

  image.baseName = lib.mkForce "ix-minimal-${pkgs.stdenv.hostPlatform.system}";
  isoImage.volumeID = lib.mkForce "ix-ark-minimal-${pkgs.stdenv.hostPlatform.uname.processor}";
}
