{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  llmAgentsPackages = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  # 応答が英語になったら日本語で書き直させる hook
  japaneseGuard = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/minorun365/claude-code-japanese-guard/4434ef4b65f87959a3d0fb0dd8ed584bcfe3cc1c/hooks/japanese-guard.py";
    hash = "sha256-+8K0a+2oOgH9MsPg/cfA1k5FYzw+n4HVeRa3NS5eofE=";
  };
  japaneseGuardCommand = "${pkgs.python3}/bin/python3 ${japaneseGuard}";
in
{
  home = {
    packages = with llmAgentsPackages; [
      claude-code
    ];

    # settings.json は Claude Code 自身も書き換えるので、リンクせず必要なキーだけマージする
    # ponytail のスキル本体は agent-skills.nix、ここはプラグイン (hook) 側
    activation.claudeCodeSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      settings="$HOME/.claude/settings.json"
      run mkdir -p "$HOME/.claude"
      [ -e "$settings" ] || echo '{}' > "$settings"
      tmp=$(mktemp)
      ${pkgs.jq}/bin/jq --arg cmd ${lib.escapeShellArg japaneseGuardCommand} '
        def guard(extra): extra + { hooks: [ { type: "command", command: $cmd } ] };
        def strip: map(select(any(.hooks[]?; (.command // "") | contains("japanese-guard")) | not));
        .hooks.Stop = ((.hooks.Stop // []) | strip) + [ guard({}) ]
        | .hooks.PreToolUse = ((.hooks.PreToolUse // []) | strip) + [ guard({ matcher: "mcp__.*__wrap_up" }) ]
        | .enabledPlugins["ponytail@ponytail"] = true
        | .extraKnownMarketplaces.ponytail.source = { source: "github", repo: "DietrichGebert/ponytail" }
      ' "$settings" > "$tmp" && run mv "$tmp" "$settings"
    '';
  };
}
