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

  # 上流の更新で置換対象が消えたとき、元の指示へ黙って戻らないよう評価を失敗させる
  replaceInSkill =
    replacements:
    { original, ... }:
    lib.foldl' (
      text:
      { from, to }:
      lib.throwIfNot (lib.hasInfix from text) "agent-skills: 置換対象が見つかりません: ${from}" (
        lib.replaceStrings [ from ] [ to ] text
      )
    ) original replacements;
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
        "engineering/pr"
        "engineering/tdd"
        "productivity/grill-me"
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
          # スキルは Nix で管理しており、CLI で入れると宣言とずれる
          transform = replaceInSkill [
            {
              from = "Give the user the command to review and run interactively, or run it only after they confirm the skill and scope:\n\n```bash\nnpx skills add <owner/repo@skill>\n```\n\n- Let the user choose project scope (default) or global scope (`-g`, only if explicitly requested).\n- Do not pass `-y` to skip confirmation prompts.";
              to = "Global skills on this machine are managed by Nix, so do not run `npx skills add -g`. Once the user confirms, add the source under `skills/registry/sources/` and select the skill in `.config/nix/home/common/agent-skills.nix`, both in `~/dotfiles`.";
            }
            {
              from = "To install it:\nnpx skills add vercel-labs/agent-skills@react-best-practices\n";
              to = "To install it, I can add it to the Nix configuration in ~/dotfiles.\n";
            }
            {
              from = "3. The install command they can run";
              to = "3. The Nix configuration change that would install it";
            }
          ];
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
          # 上流のパスはスキルのリポジトリ直下で実行する前提になっている
          transform = replaceInSkill [
            {
              from = "python3 skills/ui-ux-pro-max/scripts/search.py";
              to = "python3 \"$HOME/.agents/skills/ui-ux-pro-max/scripts/search.py\"";
            }
          ];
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
        "engineering/implement" = {
          from = "mattpocock";
          # コミットには明示的な依頼が必要という AGENTS.md の規定に合わせる
          transform = replaceInSkill [
            {
              from = "Once done, commit your work to the current branch.";
              to = "Once done, commit to the current branch only if the user asked for a commit. Otherwise leave the changes uncommitted.";
            }
            {
              from = "to review all commits made in this session. Commit any fixes on top.";
              to = "to review all changes made in this session. Commit fixes only if the user asked for commits.";
            }
          ];
        };
        "engineering/research" = {
          from = "mattpocock";
          # 小さな調査まで委譲すると、説明と報告の読み直しの分だけ割高になる
          transform = replaceInSkill [
            {
              from = "Spin up a **background agent** to do the research, so you keep working while it reads. Start it with a fresh context window.\n\nIts job:";
              to = "Do the research yourself when a few reads can answer the question. Spin up a **background agent** with a fresh context window when the question spans many sources and you have other work to do meanwhile.\n\nThe job:";
            }
          ];
        };
        "productivity/grilling" = {
          from = "mattpocock";
          transform = replaceInSkill [
            {
              from = "dispatch a sub-agent with a fresh context window to find it;";
              to = "look it up yourself, and use a sub-agent only when that takes a wide search;";
            }
          ];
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
