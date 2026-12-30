{ pkgs, ... }: {
  home.packages = with pkgs; [
    git
    fish

    bat
    eza
    fd
    fzf
    ripgrep
    zoxide
    wget
    curlie
    jq
    ni
    direnv
    gomi
    wakeonlan

    git-lfs
    delta
    lazygit
    ghq
    gh
    czg
    cargo-commitlint
    jujutsu

    act
    ttyd
    just
    typescript # typescript-tools.nvimで必要
    uv
    cxr
    pnpm
    nodejs_24
    bun
    python3
    comma

    yazi

    tdf

    udev-gothic
    udev-gothic-nf
    _1password-cli
  ];
}
