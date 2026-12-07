{ config, lib, pkgs, ... }:

{
  imports = [ ./systemd-boot.nix ];

  system.nixos = {
    distroId = "ix";
    distroName = "ιχ";
    vendorId = "root-enterprise";
    vendorName = "Root Enterprise";
  };

  # Stage 2 creates this directory before activation.
  system.activationScripts.ixConfigDirectory = lib.stringAfter [ "etc" ] ''
    ${pkgs.coreutils}/bin/rmdir /etc/nixos 2>/dev/null || true
  '';

  services.displayManager = {
    defaultSession = lib.mkIf config.services.xserver.desktopManager.cinnamon.enable
      (lib.mkDefault "cinnamon");
    sessionPackages = lib.filter
      (package: lib.elem "binnamon-session" (package.providedSessions or [ ]))
      config.environment.systemPackages;
  };

  programs.dconf.profiles.binnamon =
    lib.mkIf config.services.xserver.desktopManager.cinnamon.enable { };
}
