{ config, ... }: {
  # toString ./commitlint.toml はstore内のflakeソースを指し、switch後やGC後にリンクが切れる
  xdg.configFile."cargo-commitlint/commitlint.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/nix/home/common/programs/cargo-commitlint/commitlint.toml";
}
