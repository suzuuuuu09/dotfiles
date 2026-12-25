# `nix derivation show` の出力から、常に手元で行う組み立てを除いた.drvのパスを返す。
def uncached_packages:
  .derivations | to_entries[]
  | ((.value.env // {}) + (.value.structuredAttrs // {})) as $attrs
  | select(
      ($attrs.preferLocalBuild | tostring | IN("1", "true"))
      or ($attrs | has("allowSubstitutes") and (.allowSubstitutes | tostring | IN("", "false")))
      | not
    )
  | .key
  | if startswith("/") then . else "/nix/store/" + . end;
