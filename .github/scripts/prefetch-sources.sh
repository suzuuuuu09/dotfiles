#!/usr/bin/env bash
# Nixは評価中に外部ソースを1つずつ取得するため、評価の前に並列で取得しておく。
# 取得に失敗したソースは評価時に改めて取得されるので、ここでは失敗させない。

set -uo pipefail

# flakeのinputs
nix flake archive >/dev/null &

# npinsで固定したソース
jq -r '(.npins.pins // .pins)[] | select(.url != null) | "\(.url) \(.hash)"' \
  skills/registry/sources.lock.json \
  agents/omp/plugins/npins/sources.json |
  xargs -P 8 -L 1 bash -c \
    'nix store prefetch-file --unpack --name source --expected-hash "$1" "$0" >/dev/null'

wait
exit 0
