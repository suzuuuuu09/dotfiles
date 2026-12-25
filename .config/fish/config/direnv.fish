# Generated from direnv 2.38.2 with `direnv hook fish`.
# Regenerate this file when the direnv package is updated.
# __direnv_inputs is a local addition; carry it over when regenerating.
if not functions -q __direnv_export_eval; and command -sq direnv
    function __direnv_export_eval --on-event fish_prompt
        command direnv export fish | source
        __direnv_update_fish_complete_path

        if test "$direnv_fish_mode" != disable_arrow
            function __direnv_cd_hook --on-variable PWD
                if test "$direnv_fish_mode" = eval_after_arrow
                    set -g __direnv_export_again 0
                else
                    command direnv export fish | source
                    __direnv_update_fish_complete_path
                end
            end
        end
    end

    function __direnv_export_eval_2 --on-event fish_preexec
        if set -q __direnv_export_again
            set -e __direnv_export_again
            command direnv export fish | source
            __direnv_update_fish_complete_path
            echo
        end

        functions --erase __direnv_cd_hook
    end

    function __direnv_update_fish_complete_path
        # Runs on every prompt, and checking each directory takes milliseconds in Nix shells.
        test "$__direnv_inputs" = "$XDG_DATA_DIRS $fish_complete_path"; and return

        set -l desired
        for p in $fish_complete_path
            contains -- $p $__direnv_fish_complete_paths
            or set -a desired $p
        end

        set -l added
        for dir in (string split ':' -- $XDG_DATA_DIRS)
            test -n "$dir"; or continue
            # same normalisation as fish's share/config.fish, so contains matches its own entries
            set -l completions_dir (string replace -r '([^/])/$' '$1' -- $dir)/fish/vendor_completions.d
            if test -d "$completions_dir"; and not contains -- $completions_dir $desired
                set -a desired $completions_dir
                set -a added $completions_dir
            end
        end
        set -g __direnv_fish_complete_paths $added

        # every assignment makes fish unload autoloaded completions (complete_invalidate_path)
        if test (count $desired) -ne (count $fish_complete_path); or test "$desired" != "$fish_complete_path"
            set -g fish_complete_path $desired
        end
        set -g __direnv_inputs "$XDG_DATA_DIRS $fish_complete_path"
    end
end
