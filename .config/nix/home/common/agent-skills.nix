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
        "engineering/code-review"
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
        };
        caveman = {
          from = "caveman";
          path = "caveman";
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
        find-docs = {
          from = "context7";
          path = "find-docs";
          transform =
            {
              original,
              dependencies,
            }:
            ''
              ${builtins.replaceStrings
                [
                  ''
                    Retrieve current documentation and code examples for any library using the Context7 CLI.

                    Make sure the CLI is up to date before running commands:

                    ```bash
                    npm install -g ctx7@latest
                    ```

                    Or run directly without installing:

                    ```bash
                    npx ctx7@latest <command>
                    ```
                  ''
                  "ctx7 library <name> <query>"
                  "ctx7 docs <libraryId> <query>"
                  "ctx7 library react"
                  "ctx7 library nextjs"
                  "ctx7 library prisma"
                  "ctx7 docs /vercel/next.js"
                  "ctx7 docs /facebook/react"
                  "ctx7 docs /prisma/prisma"
                  "ctx7 login"
                ]
                [
                  ''
                    Retrieve current documentation and code examples for any library using the Context7 CLI.

                    Do not install Context7 globally.
                    Always run Context7 directly with npx:

                    ```bash
                    npx ctx7@latest <command>
                    ```
                  ''
                  "npx ctx7@latest library <name> <query>"
                  "npx ctx7@latest docs <libraryId> <query>"
                  "npx ctx7@latest library react"
                  "npx ctx7@latest library nextjs"
                  "npx ctx7@latest library prisma"
                  "npx ctx7@latest docs /vercel/next.js"
                  "npx ctx7@latest docs /facebook/react"
                  "npx ctx7@latest docs /prisma/prisma"
                  "npx ctx7@latest login"
                ]
                original
              }

              ## Local policy

              Do not run:

              ```bash
              npm install -g ctx7@latest
              ```

              Always use:

              ```bash
              npx ctx7@latest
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
