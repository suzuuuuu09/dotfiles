abbr -a sc "source $FISH_CONFIG_DIR/config.fish"

# ls
alias ls "eza --icons --git"
abbr -a la "ls -aF --ignore-glob=.DS_Store"
abbr -a ll "ls -lF"
abbr -a lt "ls -TF"

# Change Directory
alias cdi zi
abbr -a j z
abbr -a ji zi
abbr -a .. "z .."
abbr -a ... "z ../.."
abbr -a .... "z ../../.."
abbr -a ..... "z ../../../.."

abbr -a pbc pbcopy
abbr -a pbp pbpaste

abbr -a o open

# Pipe Abbreviations
pipeabbr C pbcopy

# Aliases to alternative tools
alias find fd
alias grep "rg --color=always"
alias curl curlie
alias rm gomi

# +----------------------------------------------------------+
# |                         Homebrew                         |
# +----------------------------------------------------------+
abbr -a br brew
abbr -a bi "brew install"
abbr -a bu "brew upgrade"
abbr -a bui "brew uninstall"

# +----------------------------------------------------------+
# |                          Neovim                          |
# +----------------------------------------------------------+
alias vim nvim
abbr -a nv nvim
abbr -a nvc "nvim $XDG_CONFIG_HOME"
abbr -a nvn "nvim $XDG_CONFIG_HOME/nvim"

# +----------------------------------------------------------+
# |                            AI                            |
# +----------------------------------------------------------+
abbr -a co codex
abbr -a cor "codex resume"

# @antfu/ni
abbr -a nx nlx

# +----------------------------------------------------------+
# |                          Herdr                           |
# +----------------------------------------------------------+
abbr -a h herdr

# +----------------------------------------------------------+
# |                           Git                            |
# +----------------------------------------------------------+
abbr -a lg lazygit
abbr -a grc "gh repo create"

# +----------------------------------------------------------+
# |                          Direnv                          |
# +----------------------------------------------------------+
abbr -a de "direnv allow"

# +----------------------------------------------------------+
# |                           ghq                            |
# +----------------------------------------------------------+
abbr -a gg "ghq get"

# +----------------------------------------------------------+
# |                           Nix                            |
# +----------------------------------------------------------+
abbr -a nix-clean "nix-collect-garbage -d && nix-store --optimize"
abbr -a nh-clean "nh clean all --keep-since 7d --keep 3 --optimise"
abbr -a nfu "nix flake update"
abbr -a nfc "nix flake check"
set -q __fish_os; or set -g __fish_os (uname)
switch "$__fish_os"
    case Darwin
        abbr -a nix-switch 'sudo darwin-rebuild switch --flake ~/dotfiles#(scutil --get LocalHostName)'
        abbr -a nix-build 'darwin-rebuild build --flake ~/dotfiles#(scutil --get LocalHostName)'
        abbr -a nix-check 'darwin-rebuild check --flake ~/dotfiles#(scutil --get LocalHostName)'
        abbr -a nh-switch "nh darwin switch"
        abbr -a nh-build "nh darwin build"
    case Linux
        # Use the NixOS wrapper paths directly so these commands do not depend
        # on direnv adding /run/wrappers/bin to PATH.
        abbr -a nix-switch "/run/wrappers/bin/sudo /run/current-system/sw/bin/nixos-rebuild switch --flake ~/dotfiles#suzuWsl"
        abbr -a nix-build "/run/wrappers/bin/sudo /run/current-system/sw/bin/nixos-rebuild build --flake ~/dotfiles#suzuWsl"
        abbr -a nix-check "/run/wrappers/bin/sudo /run/current-system/sw/bin/nixos-rebuild check --flake ~/dotfiles#suzuWsl"
        abbr -a nh-switch "nh os switch"
        abbr -a nh-build "nh os build"
        alias open explorer.exe
        alias xdg-open explorer.exe
        alias pbcopy clip.exe
        alias pbpaste "powershell.exe -NoProfile -Command Get-Clipboard"
end
