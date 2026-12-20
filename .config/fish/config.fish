# XDG Base Directory Specification
set -q XDG_CONFIG_HOME || set -gx XDG_CONFIG_HOME $HOME/.config
set -q XDG_DATA_HOME || set -gx XDG_DATA_HOME $HOME/.local/share
set -q XDG_CACHE_HOME || set -gx XDG_CACHE_HOME $HOME/.cache

set -gx EDITOR nvim
set -gx GIT_EDITOR nvim
set -gx VISUAL nvim
# pnpm v11+ が package-manager-store に他バージョンを自動ダウンロードするのを防ぐ
set -gx pnpm_config_pm_on_fail ignore

set -g FISH_CONFIG_DIR $HOME/.config/fish

source "$FISH_CONFIG_DIR/config/path.fish"

# Non-interactive fish is used by scripts and tools that do not need prompt
# rendering, aliases, bindings, or shell hooks.
if not status is-interactive
    return
end

set fish_greeting
set -g fish_handle_reflow 0
set -g fish_transient_prompt 1

# config/*.fish を読み込む (path.fish は上で読み込み済み)
for file in $FISH_CONFIG_DIR/config/*.fish
    test "$file" = "$FISH_CONFIG_DIR/config/path.fish"; and continue
    source $file
end
