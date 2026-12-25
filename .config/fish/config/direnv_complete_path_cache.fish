source $FISH_CONFIG_DIR/config/direnv.fish
functions -q __direnv_update_fish_complete_path; or return

functions -q __direnv_rebuild_fish_complete_path
or functions --copy __direnv_update_fish_complete_path __direnv_rebuild_fish_complete_path

function __direnv_update_fish_complete_path
    test "$__direnv_last_complete_path_inputs" = "$XDG_DATA_DIRS $fish_complete_path"; and return

    __direnv_rebuild_fish_complete_path
    set -g __direnv_last_complete_path_inputs "$XDG_DATA_DIRS $fish_complete_path"
end
