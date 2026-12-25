if not set -q __fish_os
    # Linux では uname を起動せず、同じ値を持つファイルを読む
    if test -r /proc/sys/kernel/ostype
        read -g __fish_os </proc/sys/kernel/ostype
    else
        set -g __fish_os (uname)
    end
end

switch "$__fish_os"
    case Darwin
        # Homebrew
        fish_add_path -P /opt/homebrew/bin

        # VSCode
        fish_add_path -P /Applications/Visual\ Studio\ Code.app/Contents/Resources/app/bin

        # Obsidian
        fish_add_path -P /Applications/Obsidian.app/Contents/MacOS

        # Nix system binaries
        fish_add_path -P /run/current-system/sw/bin

        # Home Manager user packages
        fish_add_path -P /etc/profiles/per-user/$USER/bin
    case Linux
        # Windows integration for NixOS-WSL
        fish_add_path -P /mnt/c/Windows/System32
end

# Node.js / npm / nvm
set -x NVM_DIR $HOME/.nvm
fish_add_path -P $HOME/.nodebrew/current/bin

# go
fish_add_path -P $HOME/go/bin

# Remove retired pyenv shims from saved and inherited paths.
if contains -- "$HOME/.pyenv/shims" $fish_user_paths
    set -U fish_user_paths (string match -v -- "$HOME/.pyenv/shims" $fish_user_paths)
end
if contains -- "$HOME/.pyenv/shims" $PATH
    set -gx PATH (string match -v -- "$HOME/.pyenv/shims" $PATH)
end

# Cursor Agent
fish_add_path -P $HOME/.local/bin

# Rust
fish_add_path -P $HOME/.cargo/bin

# mise
fish_add_path -P $HOME/.mise/bin
