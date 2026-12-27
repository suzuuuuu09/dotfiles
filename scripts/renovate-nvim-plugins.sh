#!/usr/bin/env bash
set -euo pipefail

lock_dir=.config/nvim/nvimx-lock
plugins=$(mktemp)
trap 'rm -f -- "$plugins"' EXIT

# nvimx-lock records no revision for newly added plugins, which hides them from Renovate.
jq --slurpfile lock "$lock_dir/flake.lock" '
  .plugins |= map_values(
    if [.resolvedRef, .version, .tag, .commit] | all(. == null)
    then .resolvedRef = $lock[0].nodes[.inputName].locked.rev
    else . end
  )
' "$lock_dir/plugins.json" >"$plugins"
cat "$plugins" >"$lock_dir/plugins.json"

# A plain lock preserves the exact revisions selected by Renovate.
nix run --inputs-from . nvimx#lock -- --config .config/nvim --out "$lock_dir"
