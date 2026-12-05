{
  config,
  ...
}:
{
  home = {
    stateVersion = "25.11";
    enableNixpkgsReleaseCheck = false;

    sessionVariables = {
      EDITOR = "nvim";
      GIT_EDITOR = "nvim";
      VISUAL = "nvim";
      XDG_CACHE_HOME = "${config.home.homeDirectory}/.cache";
      XDG_CONFIG_HOME = "${config.home.homeDirectory}/.config";
      XDG_DATA_HOME = "${config.home.homeDirectory}/.local/share";
      pnpm_config_pm_on_fail = "ignore";
    };
  };

  programs.home-manager.enable = true;

  imports = [
    ./programs
    ./packages.nix
    ./ai-tools.nix
    ./dotfiles.nix
    ./agent-skills.nix
    ./sops.nix
  ];
}
