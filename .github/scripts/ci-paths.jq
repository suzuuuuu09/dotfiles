def affected($patterns): any(.[]; test($patterns | join("|")));

def ci_paths:
  {
    nix: affected([
      "\\.nix$",
      "^flake\\.lock$",
      "^agents/skill-sources/sources\\.lock\\.json$",
      "^agents/omp/plugins/npins/sources\\.json$",
      "^\\.github/workflows/nix-build\\.yaml$",
      "^\\.github/actions/setup-nix/action\\.yaml$",
      "^\\.github/scripts/((prefetch-sources|uncached-packages|build-uncached)\\.sh|uncached\\.jq)$"
    ]),
    nix_locks_only: (length > 0 and all(.[]; test([
      "^flake\\.lock$",
      "^agents/skill-sources/sources\\.lock\\.json$",
      "^agents/omp/plugins/npins/sources\\.json$"
    ] | join("|")))),
    flake_lock: affected(["^flake\\.lock$"]),
    nvim: affected([
      "^\\.config/nvim/",
      "^\\.config/nix/home/common/programs/neovim/",
      "^flake\\.(lock|nix)$",
      "^\\.github/workflows/nix-nvim\\.yaml$",
      "^\\.github/actions/setup-nix/action\\.yaml$"
    ]),
    wezterm: affected([
      "^\\.config/wezterm/",
      "^\\.github/workflows/wezterm-linter\\.yaml$",
      "^\\.github/actions/setup-nix/action\\.yaml$"
    ]),
    renovate: affected([
      "^\\.github/renovate\\.jsonc$",
      "^\\.github/workflows/(renovate|renovate-config-validator)\\.yaml$",
      "^\\.github/actions/setup-nix/action\\.yaml$",
      "^scripts/(renovate-(agent-sources|nvim-plugins)\\.sh|test_renovate_(agent_sources|nvim_plugins)\\.py)$"
    ]),
    actions: affected([
      "^\\.github/(workflows|actions)/",
      "^\\.github/actionlint\\.yaml$"
    ])
  };
