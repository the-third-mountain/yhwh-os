{ pkgs, ... }:

let
  user = "user";
in
{
  networking.hostName = "wnix";
  networking.networkmanager.enable = true;

  time.timeZone = "America/Chicago";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };
  services.xserver.xkb.layout = "us";

  # Package groups, desktop, and gods are configured in selections.nix.
  environment.systemPackages = [ pkgs.git pkgs.gnumake ];

  # Optional machine-specific settings from the original configuration:
  # programs.nix-ld.enable = true;
  # programs.vim = { enable = true; package = pkgs.vim-full; };
  # services.tailscale.enable = true;
  # services.openssh = {
  #   enable = true;
  #   settings.PasswordAuthentication = false;
  #   settings.PermitRootLogin = "no";
  # };
  # hardware.bluetooth = { enable = true; powerOnBoot = false; };
  # services.blueman.enable = true;
  # nix.settings = {
  #   warn-dirty = false;
  #   download-buffer-size = 64 * 1024 * 1024;
  #   max-jobs = "auto";
  #   cores = 0;
  #   http-connections = 50;
  # };

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  users.users.${user} = {
    isNormalUser = true;
    description = "User";
    extraGroups = [ "networkmanager" "wheel" ];
  };
  security.sudo.enable = true;

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    users.${user}.imports = [ ./home/user.nix ];
  };

  system.stateVersion = "27.05";
}
