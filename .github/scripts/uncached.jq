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
