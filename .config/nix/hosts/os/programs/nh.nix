{ config, username, ... }: {
  programs.nh = {
    enable = true;
    flake = "${config.users.users.${username}.home}/dotfiles";
    clean = {
      enable = true;
      dates = "weekly";
      extraArgs = "--keep-since 14d --keep-one";
    };
  };
}
