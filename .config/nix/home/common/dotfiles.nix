{ config, ... }:
let
  dotfilesPath = "${config.home.homeDirectory}/dotfiles";
  mkLink = path: config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/${path}";
in
{
  xdg.configFile = {
    "bat".source = mkLink ".config/bat";
    "cxr".source = mkLink ".config/cxr";
    "nix".source = mkLink ".config/nix";
    "nvim".source = mkLink ".config/nvim";
    "yazi".source = mkLink ".config/yazi";
    "fish".source = mkLink ".config/fish";
    "gomi".source = mkLink ".config/gomi";
    "lazygit".source = mkLink ".config/lazygit";
    "wezterm".source = mkLink ".config/wezterm";
    "ghostty".source = mkLink ".config/ghostty";
    "btop".source = mkLink ".config/btop";
    "mise".source = mkLink ".config/mise";
    "vde".source = mkLink ".config/vde";
    "git".source = mkLink ".config/git";
    "herdr".source = mkLink ".config/herdr";
  };

  home.file = {
    ".gitconfig".source = mkLink ".gitconfig";
    ".zshrc".source = mkLink ".zshrc";
    ".zshenv".source = mkLink ".zshenv";
    ".zprofile".source = mkLink ".zprofile";
  };
}
