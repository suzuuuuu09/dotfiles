#!/usr/bin/env bash
# 引数の構成のうち、どのキャッシュにもなく実際のビルドが必要なパッケージの.drvを出力する。
# 設定ファイルの組み立てなど、Nixが常に手元で行う処理は含めない。

set -euo pipefail

attr=$1

plan=$(nix build --dry-run ".#$attr" 2>&1) || {
  printf '%s\n' "$plan" >&2
  exit 1
}
toplevel_drv=$(nix eval --raw ".#$attr.drvPath")
toplevel_out=$(nix eval --raw ".#$attr.outPath")

# 完成品がすでにあれば、ビルドするものは残っていない。
if [[ -e $toplevel_out ]] || grep -qxE " +$toplevel_out" <<<"$plan"; then
  exit
fi

to_build=$(sed -n '/will be built:$/,/will be fetched/p' <<<"$plan" |
  grep -oE '/nix/store/[^ ]+\.drv$' || true)

# トップレベルが一覧になければ、Nixの出力形式が変わって読み取りに失敗している。
if ! grep -qxF "$toplevel_drv" <<<"$to_build"; then
  printf 'Could not read the build plan of %s:\n%s\n' "$attr" "$plan" >&2
  exit 1
fi

xargs nix derivation show <<<"$to_build" |
  jq -r '
    .derivations | to_entries[]
    | ((.value.env // {}) + (.value.structuredAttrs // {})) as $attrs
    | select(
        ($attrs.preferLocalBuild | tostring | IN("1", "true"))
        or ($attrs | has("allowSubstitutes") and (.allowSubstitutes | tostring | IN("", "false")))
        | not
      )
    | .key
    | if startswith("/") then . else "/nix/store/" + . end
  '
