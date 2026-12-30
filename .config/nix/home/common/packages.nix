{ pkgs, ... }: {
  home.packages = with pkgs; [
    # Editors / Shells / Prompt
    git
    fish

    # Shell tools
    bat
    eza
    fd
    fzf
    ripgrep
    zoxide
    wget
    curlie # curl の代替
    jq
    ni # @antfu/ni
    direnv
    gomi
    wakeonlan

    # Git tools
    git-lfs
    delta
    lazygit
    ghq
    gh
    czg
    cargo-commitlint
    jujutsu

    # Dev tools
    act # GitHub Actions をローカルで実行するツール
    ttyd
    just
    typescript # typescript-tools.nvimで必要
    uv # Python
    cxr
    pnpm
    nodejs_24
    bun # cms CLI の画像変換（Bun.Image）
    python3
    comma

    # Surveillance tools
    yazi

    # PDF Viewer
    tdf

    # Fonts
    udev-gothic
    udev-gothic-nf
    _1password-cli
  ];
}
