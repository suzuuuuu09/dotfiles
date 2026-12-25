include "uncached";

def check($derivation; $expected):
  [{ derivations: { "example.drv": $derivation } } | uncached_packages] as $actual
  | if $actual == $expected then true
    else error("\($derivation): expected \($expected), got \($actual)")
    end;

[
  check({ env: { preferLocalBuild: "1" } }; []),
  check({ env: { allowSubstitutes: "" } }; []),
  check({ structuredAttrs: { preferLocalBuild: true } }; []),
  check({ structuredAttrs: { allowSubstitutes: false } }; []),
  check({ env: {} }; ["/nix/store/example.drv"]),
  check({ env: { preferLocalBuild: "", allowSubstitutes: "1" } }; ["/nix/store/example.drv"])
] | all
