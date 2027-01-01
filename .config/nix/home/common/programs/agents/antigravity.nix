{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  dotfilesPath = "${config.home.homeDirectory}/dotfiles";
  mkLink = path: config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/${path}";
  llmAgentsPackages = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  skillSources = inputs.agent-skills.lib.agent-skills.sourcesFromLock {
    manifestsDir = ../../../../../../agents/skill-sources/sources;
    lockFile = ../../../../../../agents/skill-sources/sources.lock.json;
  };
  plugins =
    map (name: skillSources.${name}.path) [
      "ponytail"
      "caveman"
      "i-have-adhd"
    ]
    ++ [ "${skillSources.pstack.path}/plugins/pstack" ];
in
{
  home = {
    packages = with llmAgentsPackages; [
      antigravity-cli
    ];

    file = {
      ".gemini/config/AGENTS.md".source = mkLink "agents/AGENTS.md";

      # 自動起動を止め、明示的に呼んだときだけ使う
      ".gemini/config/pstack-models.md".text = "session hook: off\n";
    };

    # agy plugin install はコピー先を置き換えるので、毎回入れ直してロックの版にそろえる
    activation.antigravityPlugins = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      ${lib.concatMapStringsSep "\n" (
        path: "run ${llmAgentsPackages.antigravity-cli}/bin/agy plugin install ${path}"
      ) plugins}
    '';
  };
}
