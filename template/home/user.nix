#####################
### home/user.nix ###
#####################

{ pkgs, ... }:

{
  news.display = "silent";

  # ~/.config/git
  programs.git = {
    enable = true;
    settings = {
      # user.name = "User";
      # user.email = "";
      init.defaultBranch = "master";
      pull.rebase = true;
    };
  };

  # ~/.config/gh
  # programs.gh = {
  #   enable = true;
  #   gitCredentialHelper.enable = true;
  # };

  # Base packages
  home.packages = with pkgs; [
    # dconf
    # inotify-tools
  ];

  dconf.settings."org/cinnamon/desktop/background" = {
    picture-uri = "file://${../etc/wallpapers/sinai.png}";
    picture-options = "zoom";
  };

  programs.bash.enable = true;

  # Don't delete this
  home.stateVersion = "27.05";
  systemd.user.startServices = "suggest";
}
