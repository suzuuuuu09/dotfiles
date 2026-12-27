{
  lib,
  pkgs,
  ...
}:
let
  tools = with pkgs; [
    bash-language-server
    biome
    clang-tools
    cpplint
    fish-lsp
    imagemagick
    jdt-language-server
    kulala-fmt
    lua-language-server
    nixd
    nixfmt
    prettier
    python3Packages.debugpy
    ruff
    rustfmt
    stylua
    svelte-language-server
    tailwindcss-language-server
    taplo
    tree-sitter
    ty
    typstyle
    typos-lsp
    vscode-langservers-extracted
  ];
in
{
  programs.nvimx = {
    enable = true;
    withPython3 = false;
    withRuby = false;

    # ~/.config/nvimはdotfiles.nixのout-of-storeリンクのまま使う
    manageConfig = false;
    configDir = ../../../../../nvim;
    lockDir = ../../../../../nvim/nvimx-lock;

    lock = {
      projectDir = "~/dotfiles";
      configDirRelative = ".config/nvim";
      lockDirRelative = ".config/nvim/nvimx-lock";
    };

    # LuaSnipのjsregexpはgit submoduleが必要でサンドボックス内ではビルドできない
    extraLuaPackages = ps: [ ps.jsregexp ];

    # extraPackagesはPATHの先頭に入り、direnvなどプロジェクト側のツールを隠してしまう
    extraWrapperArgs = [
      "--suffix"
      "PATH"
      ":"
      (lib.makeBinPath tools)
    ];

    # 起動時にネットワークから取得するため、サンドボックス内の起動チェックでだけ失敗する
    check.ignoreErrors = [
      "wakatime-cli"
      "kulala/config/parser.lua"
    ];
  };
}
