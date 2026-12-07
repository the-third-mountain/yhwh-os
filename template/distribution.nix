{ lib, pkgs, ... }:

{
  imports = [ ./systemd-boot.nix ];

  system.nixos = {
    distroId = "wnix";
    distroName = "wnix";
    vendorId = "root-enterprise";
    vendorName = "Root Enterprise";
  };

  # Stage 2 creates this directory before activation.
  system.activationScripts.wnixConfigDirectory = lib.stringAfter [ "etc" ] ''
    ${pkgs.coreutils}/bin/rmdir /etc/nixos 2>/dev/null || true
  '';
}
