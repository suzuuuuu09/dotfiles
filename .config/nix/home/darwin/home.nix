{
  config,
  username,
  ...
}:
let
  dotfilesPath = "${config.home.homeDirectory}/dotfiles";
  mkLink = path: config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/${path}";
in
{
  imports = [
    ./home-manager-launchd.nix
    ./packages.nix
    ./ssh.nix
  ];

  home = {
    inherit username;
    homeDirectory = "/Users/${username}";

    sessionVariables = {
      BROWSER = "open";
      HOMEBREW_PREFIX = "/opt/homebrew";
    };
  };

  targets.darwin.copyApps.enable = false;

  # macOS は nix-darwin 側の programs.nh.clean (nh clean all) で一括 GC する
  programs.nh.clean.enable = false;

  xdg.configFile = {
    "aerospace".source = mkLink ".config/aerospace";
    "karabiner".source = mkLink ".config/karabiner";
    # OmniWM が shell/ などを同じ場所に生成するため、ディレクトリごとリンクせずファイル単位でリンクする
    "omniwm/settings.luau".source = mkLink ".config/omniwm/settings.luau";
    "omniwm/init.luau".source = mkLink ".config/omniwm/init.luau";
    "omniwm/shell/shell.luau".source = mkLink ".config/omniwm/shell/shell.luau";
  };
}
