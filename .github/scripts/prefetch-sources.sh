#!/usr/bin/env bash
# Nixは評価中に外部ソースを1つずつ取得するため、評価の前にまとめて取得しておく。
# 取得に失敗したソースは評価時に改めて取得されるので、ここでは失敗させない。
# macOSは小さいファイルの書き込みで頭打ちになり、並列にしても速くならない。

set -uo pipefail

# flakeのinputs (prefetch-inputsで並列にしても、全体の時間は変わらない)
nix flake archive >/dev/null &

# npinsで固定したソースのうち、fetchTarballで取得されるもの
jq -r '(.npins.pins // .pins)[] | select(.url != null and .submodules != true and .unpack != false) | "\(.url) \(.hash)"' \
  agents/skill-sources/sources.lock.json \
  agents/omp/plugins/npins/sources.json |
  xargs -P 8 -L 1 bash -c \
    'nix store prefetch-file --unpack --name source --expected-hash "$1" "$0" >/dev/null'

wait
exit 0
