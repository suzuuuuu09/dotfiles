#!/usr/bin/env bash

set -euo pipefail

attr=$1

plan=$(nix build --dry-run ".#$attr" 2>&1) || {
  printf '%s\n' "$plan" >&2
  exit 1
}
toplevel_drv=$(nix eval --raw ".#$attr.drvPath")
toplevel_out=$(nix eval --raw ".#$attr.outPath")

if [[ -e $toplevel_out ]] || grep -qxE " +$toplevel_out" <<<"$plan"; then
  exit
fi

to_build=$(sed -n '/will be built:$/,/will be fetched/p' <<<"$plan" |
  grep -oE '/nix/store/[^ ]+\.drv$' || true)

if ! grep -qxF "$toplevel_drv" <<<"$to_build"; then
  printf 'Could not read the build plan of %s:\n%s\n' "$attr" "$plan" >&2
  exit 1
fi

xargs nix derivation show <<<"$to_build" |
  jq -r -L "$(dirname "$0")" 'include "uncached"; uncached_packages'
