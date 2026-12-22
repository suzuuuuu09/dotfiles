# https://github.com/Kyure-A/agent-skills-nix
# Agent Skillsを管理している
# ~/.agents/skills (デフォルトの配置) にスキルを配置するための設定
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  agentsSkillsDir = "${config.home.homeDirectory}/.agents/skills";
  agentsBundle = config.programs.agent-skills.targetBundlePaths.agents;
  # Antigravity scans each entry in skills.json one level deep and does not
  # expand ~, so collect every skill parent directory from the agents bundle.
  antigravitySkillsJson =
    pkgs.runCommand "antigravity-skills.json"
      {
        nativeBuildInputs = [ pkgs.jq ];
      }
      ''
        shopt -s nullglob
        agents_skills_dir=${lib.escapeShellArg agentsSkillsDir}
        agents_bundle=${lib.escapeShellArg "${agentsBundle}"}

        scan_dir() {
          local dir="$1"
          local rel="$2"
          local entry name child_rel parent_dir

          for entry in "$dir"/*; do
            [ -d "$entry" ] || continue
            name="''${entry##*/}"
            if [ -f "$entry/SKILL.md" ]; then
              if [ -n "$rel" ]; then
                parent_dir="$agents_skills_dir/$rel"
              else
                parent_dir="$agents_skills_dir"
              fi
              printf '%s\n' "$parent_dir"
            else
              if [ -n "$rel" ]; then
                child_rel="$rel/$name"
              else
                child_rel="$name"
              fi
              scan_dir "$entry" "$child_rel"
            fi
          done
        }

        scan_dir "$agents_bundle" "" |
          LC_ALL=C sort -u |
          jq -R -s 'split("\n") | map(select(length > 0)) | { entries: map({ path: . }) }' > "$out"
      '';
in
{
  imports = [
    inputs.agent-skills.homeManagerModules.default
  ];

  programs.agent-skills = {
    enable = true;

    # スキルのソースを定義 (複数のソースを指定可能)
    sources =
      (inputs.agent-skills.lib.agent-skills.sourcesFromLock {
        manifestsDir = ../../../../skills/registry/sources;
        lockFile = ../../../../skills/registry/sources.lock.json;
      })
      // {
        # +----------------------------------------------------------+
        # | ローカルパスから参照                                     |
        # +----------------------------------------------------------+
        # 自作のスキル
        personal = {
          path = "${inputs.self}/skills";
        };
      };

    # 使うスキルを指定 (sourcesのキーを参照)
    skills = {
      enableAll = [
        "personal"
      ];

      enable = [
        # "engineering/code-review"
        "engineering/codebase-design"
        "engineering/diagnosing-bugs"
        "engineering/domain-modeling"
        "engineering/grill-with-docs"
        "engineering/implement"
        "engineering/pr"
        "engineering/research"
        "engineering/tdd"
        "productivity/grill-me"
        "productivity/grilling"
        "productivity/writing-for-agents"
      ];

      # 外部からのスキルを使う
      explicit = {
        ponytail = {
          from = "ponytail";
          path = "ponytail";
          # Claude Code ではプラグイン側の同じスキルを使う
          agents = [
            "agents"
            "antigravity"
          ];
        };
        caveman = {
          from = "caveman";
          path = "caveman";
          # Opus 5.6 では返答が読みにくくなるため、Claude Code には配らない
          agents = [
            "agents"
            "antigravity"
          ];
        };
        frontend-design = {
          from = "anthropics";
          path = "frontend-design";
        };
        find-skills = {
          from = "vercel";
          path = "find-skills";
        };
        web-design-guidelines = {
          from = "v-agent";
          path = "web-design-guidelines";
        };
        empirical-prompt-tuning = {
          from = "mizchi";
          path = "meta/empirical-prompt-tuning";
        };
        ui-ux-pro-max = {
          from = "ui-ux-pro-max";
          path = ".claude/skills/ui-ux-pro-max";
        };
        stop-ai-slop-jp = {
          from = "stop-ai-slop-jp";
          path = ".";
        };
        handoff = {
          from = "handoff";
          path = ".";
        };
        japanese-tech-writing = {
          from = "japanese-tech-writing";
          path = ".";
        };
        herdr = {
          from = "herdr";
          path = "herdr";
        };
        # Orca の `skills install` は Nix 管理の ~/.agents/skills に書くため適用で消える
        orchestration = {
          from = "orca";
          path = "orchestration";
        };
        agent-browser = {
          from = "agent-browser";
          path = "agent-browser";

          transform =
            {
              original,
              dependencies,
            }:
            ''
              ${builtins.replaceStrings
                [
                  "allowed-tools: Bash(agent-browser:*), Bash(npx agent-browser:*)"
                  "Install: `npm i -g agent-browser && agent-browser install`"
                  "agent-browser skills get core"
                  "agent-browser skills get core --full"
                  "agent-browser skills get electron"
                  "agent-browser skills get slack"
                  "agent-browser skills get dogfood"
                  "agent-browser skills get vercel-sandbox"
                  "agent-browser skills get agentcore"
                  "agent-browser skills list"
                  "agent-browser install"
                ]
                [
                  "allowed-tools: Bash(npx agent-browser@latest:*)"
                  "Install: do not install the CLI globally. Use `npx agent-browser@latest`. Run `npx agent-browser@latest install` when the browser needs to be installed."
                  "npx agent-browser@latest skills get core"
                  "npx agent-browser@latest skills get core --full"
                  "npx agent-browser@latest skills get electron"
                  "npx agent-browser@latest skills get slack"
                  "npx agent-browser@latest skills get dogfood"
                  "npx agent-browser@latest skills get vercel-sandbox"
                  "npx agent-browser@latest skills get agentcore"
                  "npx agent-browser@latest skills list"
                  "npx agent-browser@latest install"
                ]
                original
              }

              ## Local policy

              Do not install the agent-browser CLI globally:

              ```bash
              npm install -g agent-browser
              ```

              Always run the CLI with:

              ```bash
              npx agent-browser@latest <command>
              ```

              Browser setup is still allowed and may be needed on first use:

              ```bash
              npx agent-browser@latest install
              ```

              Before browser automation, load the workflow:

              ```bash
              npx agent-browser@latest skills get core
              ```

              If full command details are needed:

              ```bash
              npx agent-browser@latest skills get core --full
              ```

              If doctor reports a daemon version mismatch, close the stale daemon:

              ```bash
              npx agent-browser@latest --session default close
              ```
            '';
        };
      };
    };

    # どこにスキルを配置するか
    targets = {
      agents.enable = true; # ~/.agents/skills にスキルを配置
      antigravity.enable = true; # ~/.gemini/config/skills にスキルを配置
      claude.enable = true; # ~/.claude/skills にスキルを配置
    };
  };

  home.file.".gemini/config/skills.json".source = antigravitySkillsJson;
}
