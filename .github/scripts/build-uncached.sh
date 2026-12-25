#!/usr/bin/env bash
# 引数の構成のうち、どのキャッシュにもないパッケージだけをビルドする。

set -euo pipefail

uncached=$(bash "$(dirname "$0")/uncached-packages.sh" "$1")

if [[ -z $uncached ]]; then
  echo "All packages are cached."
  exit
fi

printf '%s\n' "$uncached"

# .drvを直接指定すると、flake.nixのキャッシュ設定は読まれない。
flake_config() {
  nix eval --raw --file flake.nix "nixConfig.$1" --apply toString
}

sed 's/$/^*/' <<<"$uncached" |
  xargs nix build --show-trace --keep-going --no-link \
    --option extra-substituters "$(flake_config extra-substituters)" \
    --option extra-trusted-public-keys "$(flake_config extra-trusted-public-keys)"
