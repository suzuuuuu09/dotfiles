if not set -q __fish_os
    if test -r /proc/sys/kernel/ostype
        read -g __fish_os </proc/sys/kernel/ostype
    else
        set -g __fish_os (uname)
    end
end

switch "$__fish_os"
    case Darwin
        fish_add_path -P /opt/homebrew/bin

        fish_add_path -P /Applications/Visual\ Studio\ Code.app/Contents/Resources/app/bin

        fish_add_path -P /Applications/Obsidian.app/Contents/MacOS

        fish_add_path -P /run/current-system/sw/bin

        fish_add_path -P /etc/profiles/per-user/$USER/bin
    case Linux
        fish_add_path -P /mnt/c/Windows/System32
end

set -x NVM_DIR $HOME/.nvm
fish_add_path -P $HOME/.nodebrew/current/bin

fish_add_path -P $HOME/go/bin

if contains -- "$HOME/.pyenv/shims" $fish_user_paths
    set -U fish_user_paths (string match -v -- "$HOME/.pyenv/shims" $fish_user_paths)
end
if contains -- "$HOME/.pyenv/shims" $PATH
    set -gx PATH (string match -v -- "$HOME/.pyenv/shims" $PATH)
end

fish_add_path -P $HOME/.local/bin

fish_add_path -P $HOME/.cargo/bin

fish_add_path -P $HOME/.mise/bin
