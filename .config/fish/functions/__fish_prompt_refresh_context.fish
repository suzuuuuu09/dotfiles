function __fish_prompt_has_marker --description 'Check whether the current directory contains one of these paths.'
    for marker in $argv
        test -e "$marker"; and return 0
    end

    return 1
end

function __fish_prompt_has_extension --description 'Check whether the current directory contains a file with one of these extensions.'
    for extension in $argv
        contains -- "$extension" $__fish_prompt_context_extensions; and return 0
    end

    return 1
end

function __fish_prompt_version --argument-names tool_command --description 'Read a tool version for the cached prompt context.'
    set -l tool_path (command -v $tool_command 2>/dev/null)
    test -n "$tool_path"; or return 1

    set -l cache_key "$tool_path:"(string join ' ' -- $argv)
    if set -q __fish_prompt_version_cache_keys
        set -l idx (contains -i -- "$cache_key" $__fish_prompt_version_cache_keys)
        if test -n "$idx"
            set -l cached_value $__fish_prompt_version_cache_vals[$idx]
            if test -n "$cached_value"
                printf '%s' "$cached_value"
                return 0
            end
            return 1
        end
    end

    set -l output (command $argv 2>&1)
    set -l prompt_version (string match --regex --groups-only --max 1 '([0-9]+(\.[0-9]+)+)' -- $output)
    set -ga __fish_prompt_version_cache_keys "$cache_key"
    if test -n "$prompt_version"
        set -ga __fish_prompt_version_cache_vals "$prompt_version[1]"
        printf '%s' $prompt_version[1]
        return 0
    end

    set -ga __fish_prompt_version_cache_vals ''
    return 1
end

function __fish_prompt_find_git_dir --description 'Locate the current Git worktree root and gitdir without spawning git.'
    set -l dir $PWD
    while true
        if test -d "$dir/.git"
            set -g __fish_prompt_context_git_root "$dir"
            set -g __fish_prompt_context_git_dir "$dir/.git"
            return 0
        else if test -f "$dir/.git"
            set -l gitfile_line
            read -l gitfile_line <"$dir/.git"
            set -l gitdir_path (string match --regex --groups-only --max 1 '^gitdir:\s*(.+)$' -- "$gitfile_line")
            if test -n "$gitdir_path"
                if not string match -q '/*' -- "$gitdir_path"
                    set gitdir_path "$dir/$gitdir_path"
                end
                set -g __fish_prompt_context_git_root "$dir"
                set -g __fish_prompt_context_git_dir "$gitdir_path"
                return 0
            end
        end

        set -l prev "$dir"
        set dir (path dirname -- "$dir")
        if test "$dir" = "$prev"
            break
        end
    end

    set -g __fish_prompt_context_git_root
    set -g __fish_prompt_context_git_dir
    return 1
end

function __fish_prompt_memory --description 'Read the approximate used and total memory.'
    switch "$__fish_prompt_context_os"
        case Darwin
            if not set -q __fish_prompt_mem_total_bytes
                set -l total_bytes (sysctl -n hw.memsize 2>/dev/null)
                if test -z "$total_bytes"
                    return 1
                end
                set -g __fish_prompt_mem_total_bytes "$total_bytes"
                set -g __fish_prompt_mem_total_gb (math --scale 0 "$total_bytes / 1073741824")
            end

            set -l vmstat (vm_stat 2>/dev/null)
            set -l page_size (string match --regex --groups-only --max 1 'page size of ([0-9]+) bytes' -- $vmstat)
            set -l free_pages (string match --regex --groups-only --max 1 '^Pages free:\s+([0-9]+)' -- $vmstat)
            set -l inactive_pages (string match --regex --groups-only --max 1 '^Pages inactive:\s+([0-9]+)' -- $vmstat)
            set -l speculative_pages (string match --regex --groups-only --max 1 '^Pages speculative:\s+([0-9]+)' -- $vmstat)
            set -l purgeable_pages (string match --regex --groups-only --max 1 '^Pages purgeable:\s+([0-9]+)' -- $vmstat)
            if test -z "$page_size"; or test -z "$free_pages"; or test -z "$inactive_pages"; or test -z "$speculative_pages"; or test -z "$purgeable_pages"
                return 1
            end

            set -l available_pages (math "$free_pages[1] + $inactive_pages[1] + $speculative_pages[1] + $purgeable_pages[1]")
            set -l used_gb (math --scale 0 "($__fish_prompt_mem_total_bytes - $available_pages * $page_size[1]) / 1073741824")
            printf '%s/%sGB' $used_gb $__fish_prompt_mem_total_gb
        case Linux
            if not test -r /proc/meminfo
                return 1
            end

            set -l total_kb (string match --regex --groups-only --max 1 '^MemTotal:\s+([0-9]+)' </proc/meminfo)
            set -l available_kb (string match --regex --groups-only --max 1 '^MemAvailable:\s+([0-9]+)' </proc/meminfo)
            if test -z "$total_kb"; or test -z "$available_kb"
                return 1
            end

            set -l total_gb (math --scale 0 "$total_kb[1] / 1048576")
            set -l used_gb (math --scale 0 "($total_kb[1] - $available_kb[1]) / 1048576")
            printf '%s/%sGB' $used_gb $total_gb
    end

    return 1
end

function __fish_prompt_os_text --description 'Return the current OS icon and optional WSL label.'
    switch "$__fish_prompt_context_os"
        case Darwin
            printf '\uf179'
        case Linux
            if test -r /proc/version; and string match --quiet --ignore-case '*microsoft*' </proc/version
                printf 'WSL at \uf17c'
            else
                printf '\uf31b'
            end
        case '*'
            printf '\ue62a'
    end
end

function __fish_prompt_aws_text --description 'Read the active AWS profile and region without loading credentials.'
    set -l profile $AWS_PROFILE[1]
    set -l profile_is_set 0
    if test -n "$profile"
        set profile_is_set 1
    else if test -n "$AWS_DEFAULT_PROFILE"
        set profile $AWS_DEFAULT_PROFILE[1]
        set profile_is_set 1
    end
    set -l region $AWS_REGION[1]
    test -n "$region" || set region $AWS_DEFAULT_REGION[1]

    test -n "$profile" || set profile default

    if test $profile_is_set = 0; and test -z "$region"
        return 1
    end
    if test -n "$region"
        printf '%s@%s' $profile $region
    else if test -n "$profile"
        printf '%s' $profile
    else
        printf '%s' $region
    end
end

function __fish_prompt_add_language --argument-names language_type --description 'Add a detected language/tool to the cached context.'
    set -l prompt_version (__fish_prompt_version $argv[2..-1])
    if test -z "$prompt_version"
        if test "$language_type" != node
            set prompt_version 'NO VERSION'
        end
    end
    if test "$language_type" = cf
        set prompt_version "cf $prompt_version[1]"
    end
    set --append __fish_prompt_context_language_types $language_type
    set --append __fish_prompt_context_language_values "$prompt_version[1]"
end

function __fish_prompt_refresh_context --description 'Refresh prompt data that changes when the working directory changes.'
    set -g __fish_prompt_context_pwd $PWD
    if not set -q __fish_prompt_context_os
        set -g __fish_prompt_context_os (set -q __fish_os; and printf '%s' $__fish_os; or uname)
    end
    set -g __fish_prompt_context_memory (__fish_prompt_memory)
    if not set -q __fish_prompt_context_is_root
        set -g __fish_prompt_context_is_root 0
        test (id -u) -eq 0; and set -g __fish_prompt_context_is_root 1
    end

    set -l prev_git_root "$__fish_prompt_context_git_root"
    if not __fish_prompt_find_git_dir
        set -g __fish_prompt_context_git_remote 0
        set -g __fish_prompt_context_git_url
    else if test "$__fish_prompt_context_git_root" != "$prev_git_root"
        set -g __fish_prompt_context_git_remote 0
        set -g __fish_prompt_context_git_url
        set -l git_remote_info (command git remote -v 2>/dev/null)
        if test (count $git_remote_info) -gt 0
            set -g __fish_prompt_context_git_remote 1
            set -g __fish_prompt_context_git_url (string match --regex --groups-only --max 1 '^[^[:space:]]+[[:space:]]+(.+)[[:space:]]+\(fetch\)$' -- "$git_remote_info[1]")
        end
    end

    set -g __fish_prompt_context_aws (__fish_prompt_aws_text)
    set -g __fish_prompt_context_language_types
    set -g __fish_prompt_context_language_values

    set -l entries *
    set -g __fish_prompt_context_extensions (path extension -- $entries | path sort --unique)

    if __fish_prompt_has_extension .js .ts; or __fish_prompt_has_marker package.json .nvmrc pnpm-workspace.yaml .pnpmfile.cjs .vue
        __fish_prompt_add_language node node --version
    end

    if __fish_prompt_has_extension .py .ipynb; or __fish_prompt_has_marker pyproject.toml setup.py venv.bak
        set -l python_version (__fish_prompt_version python --version)
        if test -n "$python_version"
            set -l virtualenv
            if test -n "$VIRTUAL_ENV"
                set virtualenv (path basename "$VIRTUAL_ENV")
            end
            if test -n "$virtualenv"
                set python_version "$virtualenv $python_version[1]"
            end
        else
            set python_version 'NO VERSION'
        end
        set --append __fish_prompt_context_language_types python
        set --append __fish_prompt_context_language_values $python_version[1]
    end

    if test -n "$__fish_prompt_context_aws"
        set --append __fish_prompt_context_language_types aws
        set --append __fish_prompt_context_language_values $__fish_prompt_context_aws
    end

    if __fish_prompt_has_marker manifest.yml mta.yaml
        __fish_prompt_add_language cf cf version
    end

    if __fish_prompt_has_extension .cmake; or __fish_prompt_has_marker CMakeLists.txt
        __fish_prompt_add_language cmake cmake --version
    end

    if __fish_prompt_has_extension .dart; or __fish_prompt_has_marker pubspec.yaml pubspec.yml pubspec.lock .dart_tool
        __fish_prompt_add_language dart dart --version
        __fish_prompt_add_language flutter flutter --version
    end

    if __fish_prompt_has_extension .cs .csx .vb .sln .slnx .slnf .csproj .vbproj .fs .fsx .fsproj; or __fish_prompt_has_marker global.json
        __fish_prompt_add_language dotnet dotnet --version
    end

    if __fish_prompt_has_extension .go; or __fish_prompt_has_marker go.mod go.sum go.work go.work.sum
        __fish_prompt_add_language go go version
    end

    if __fish_prompt_has_extension .java .class .gradle .jar .clj .cljc; or __fish_prompt_has_marker pom.xml build.gradle.kts build.sbt .java-version .deps.edn project.clj build.boot
        __fish_prompt_add_language java java -version
    end

    if __fish_prompt_has_extension .kt .kts .ktm
        __fish_prompt_add_language kotlin kotlin -version
    end

    if __fish_prompt_has_extension .lua .rockspec; or __fish_prompt_has_marker .luacheckrc
        __fish_prompt_add_language lua lua -v
    end

    if __fish_prompt_has_extension .rs; or __fish_prompt_has_marker Cargo.toml Cargo.lock
        __fish_prompt_add_language rust rustc --version
    end
end
