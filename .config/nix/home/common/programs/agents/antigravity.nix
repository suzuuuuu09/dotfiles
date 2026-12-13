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
    manifestsDir = ../../../../../../skills/registry/sources;
    lockFile = ../../../../../../skills/registry/sources.lock.json;
  };
  # Antigravity はプラグイン独自のエージェントを通常の4倍の使用枠で課金すると
  # 報告されているため (google-antigravity/antigravity-cli#1890)、agents/ を除く
  pstackPlugin = pkgs.runCommand "pstack-plugin" { } ''
    mkdir -p "$out"
    cp -R ${skillSources.pstack.path}/plugins/pstack/. "$out"/
    chmod -R u+w "$out"
    rm -rf "$out/agents"
  '';
  plugins =
    map (name: skillSources.${name}.path) [
      "ponytail"
      "i-have-adhd"
    ]
    ++ [ pstackPlugin ];
in
{
  home = {
    packages = with llmAgentsPackages; [
      antigravity-cli
    ];

    file = {
      ".gemini/config/AGENTS.md".source = mkLink "codex/AGENTS.md";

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
