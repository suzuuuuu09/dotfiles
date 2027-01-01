include "ci-paths";

def check($files; $expected):
  ($files | ci_paths | to_entries | map(select(.value) | .key) | sort) as $actual
  | if $actual == ($expected | sort) then true
    else error("\($files): expected \($expected), got \($actual)")
    end;

[
  check([]; []),
  check(["README.md", "flake.lock.backup"]; []),
  check(["flake.lock"]; ["nix", "nix_locks_only", "flake_lock", "nvim"]),
  check(["flake.nix"]; ["nix", "nvim"]),
  check([".config/nix/home-manager/programs/fish.nix"]; ["nix"]),
  check(["agents/skill-sources/sources.lock.json"]; ["nix", "nix_locks_only"]),
  check(["agents/omp/plugins/npins/sources.json"]; ["nix", "nix_locks_only"]),
  check(["flake.lock", "flake.nix"]; ["nix", "flake_lock", "nvim"]),
  check(["flake.lock", "README.md"]; ["nix", "flake_lock", "nvim"]),
  check([".config/nvim/nvimx-lock/plugins.json"]; ["nvim"]),
  check([".config/nix/home/common/programs/neovim/tools.nix"]; ["nix", "nvim"]),
  check([".config/wezterm/wezterm.lua"]; ["wezterm"]),
  check([".github/renovate.jsonc"]; ["renovate"]),
  check(["scripts/test_renovate_agent_sources.py"]; ["renovate"]),
  check(["scripts/renovate-agent-sources.sh"]; ["renovate"]),
  check(["scripts/test_renovate_nvim_plugins.py"]; ["renovate"]),
  check(["scripts/renovate-nvim-plugins.sh"]; ["renovate"]),
  check([".github/workflows/nix-build.yaml"]; ["nix", "actions"]),
  check([".github/scripts/prefetch-sources.sh"]; ["nix"]),
  check([".github/scripts/uncached-packages.sh"]; ["nix"]),
  check([".github/scripts/build-uncached.sh"]; ["nix"]),
  check([".github/scripts/uncached.jq"]; ["nix"]),
  check([".github/workflows/nix-nvim.yaml"]; ["nvim", "actions"]),
  check([".github/workflows/wezterm-linter.yaml"]; ["wezterm", "actions"]),
  check([".github/workflows/renovate.yaml"]; ["renovate", "actions"]),
  check([".github/workflows/renovate-config-validator.yaml"]; ["renovate", "actions"]),
  check([".github/workflows/renovate-merge.yaml"]; ["actions"]),
  check([".github/actionlint.yaml"]; ["actions"]),
  check([".github/actions/setup-nix/action.yaml"]; ["nix", "nvim", "wezterm", "renovate", "actions"]),
  check([".config/nvim/deleted.lua", ".config/wezterm/new name.lua"]; ["nvim", "wezterm"])
] | all
