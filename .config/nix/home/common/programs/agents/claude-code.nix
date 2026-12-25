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
  # 応答が英語になったら日本語で書き直させる hook
  japaneseGuardSrc = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/minorun365/claude-code-japanese-guard/4434ef4b65f87959a3d0fb0dd8ed584bcfe3cc1c/hooks/japanese-guard.py";
    hash = "sha256-+8K0a+2oOgH9MsPg/cfA1k5FYzw+n4HVeRa3NS5eofE=";
  };
  # 会話ログ全体を応答のたびに読むと、300MB で2秒以上待たされる
  japaneseGuard = pkgs.runCommand "japanese-guard.py" { } ''
    patch --fuzz=0 --output=$out ${japaneseGuardSrc} ${./japanese-guard-tail-read.patch}
  '';
  # -P がないと、Python が起動のたびに /nix/store 全体を列挙する
  japaneseGuardCommand = "${pkgs.python3}/bin/python3 -P ${japaneseGuard}";
  agentsBundle = config.programs.agent-skills.targetBundlePaths.agents;
in
{
  home = {
    packages = with llmAgentsPackages; [
      claude-code
    ];

    # Codex と同じガイドラインを共有する
    file = {
      ".claude/CLAUDE.md".source = mkLink "agents/AGENTS.md";
      ".claude/guide".source = mkLink "agents/guide";

      # 自動起動を止め、明示的に呼んだときだけ使う
      ".claude/pstack-models.md".text = "session hook: off\n";
    };

    # settings.json は Claude Code 自身も書き換えるので、リンクせず必要なキーだけマージする
    # ponytail / caveman のスキル本体は agent-skills.nix、ここはプラグイン (hook) 側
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
        | .extraKnownMarketplaces.ponytail.source = { source: "github", repo: "DietrichGebert/ponytail" }
        | .extraKnownMarketplaces.caveman.source = { source: "github", repo: "JuliusBrussee/caveman" }
        | .extraKnownMarketplaces."i-have-adhd".source = { source: "github", repo: "ayghri/i-have-adhd" }
        | .extraKnownMarketplaces.trailofbits.source = { source: "github", repo: "trailofbits/skills" }
        | .extraKnownMarketplaces."pstack-claude".source = { source: "github", repo: "michael-denyer/pstack-claude" }
        | .enabledPlugins += {
            "pstack@pstack-claude": true,
            "ponytail@ponytail": true,
            "caveman@caveman": false,
            "i-have-adhd@i-have-adhd": true,
            "static-analysis@trailofbits": true,
            "audit-context-building@trailofbits": true,
            "variant-analysis@trailofbits": true
          }
      ' "$settings" > "$tmp" && run mv "$tmp" "$settings"
    '';

    # agent-skills の claude ターゲットは ~/.claude/skills 全体を引き取り、Claude Code が
    # 書く synced/ と衝突するので使わない。~/.agents/skills のスキルを1つずつリンクする
    # ponytail / caveman はプラグイン側が同じスキルを持つので除く
    activation.claudeCodeSkills = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      skills="$HOME/.claude/skills"
      run mkdir -p "$skills"

      for link in "$skills"/*; do
        [ -L "$link" ] || continue
        case "$(readlink "$link")" in
          /nix/store/*-agent-skills-bundle* | */.agents/skills/ponytail*) run rm -- "$link" ;;
        esac
      done

      while IFS= read -r skill; do
        dir=''${skill%/SKILL.md}
        name=''${dir##*/}
        link="$skills/$name"
        case "$name" in ponytail* | caveman*) continue ;; esac
        if [ -L "$link" ] || [ ! -e "$link" ]; then
          run ln -sfn -- "$dir" "$link"
        fi
      done < <(${pkgs.findutils}/bin/find -L ${agentsBundle} -name SKILL.md -not -path '*/.system/*')
    '';
  };
}
