{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  llmAgentsPackages = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  skillSources = inputs.agent-skills.lib.agent-skills.sourcesFromLock {
    manifestsDir = ../../../../../../skills/registry/sources;
    lockFile = ../../../../../../skills/registry/sources.lock.json;
  };
  plugins = map (name: skillSources.${name}.path) [
    "ponytail"
    "i-have-adhd"
  ];
in
{
  home = {
    packages = with llmAgentsPackages; [
      antigravity-cli
    ];

    # agy plugin install はコピー先を置き換えるので、毎回入れ直してロックの版にそろえる
    activation.antigravityPlugins = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      ${lib.concatMapStringsSep "\n" (
        path: "run ${llmAgentsPackages.antigravity-cli}/bin/agy plugin install ${path}"
      ) plugins}
    '';
  };
}
