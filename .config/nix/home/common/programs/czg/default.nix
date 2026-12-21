{ config, ... }: {
  # toString ./.commitlintrc.cjs はstore内のflakeソースを指し、switch後やGC後にリンクが切れる
  home.file.".commitlintrc.cjs".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/nix/home/common/programs/czg/.commitlintrc.cjs";
}
