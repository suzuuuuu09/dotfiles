{ config, lib, ... }: {
  programs.nh = {
    enable = true;
    flake = "${config.home.homeDirectory}/dotfiles";
    clean = {
      enable = lib.mkDefault true;
      dates = "weekly";
      extraArgs = [
        "--keep-since"
        "7d"
        "--keep"
        "3"
        "--optimise"
      ];
    };
  };
}
