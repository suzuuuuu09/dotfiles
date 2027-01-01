---
name: write-skills
description: Guides creating, editing, and lightly checking Agent Skills, including dotfiles registration. Use when writing, changing, renaming, removing, or registering a skill, or when asked to check one.
---

# Write Skills

## Before creating

Create a skill only for recurring work that needs local knowledge or specialized judgment. Otherwise, extend an existing one.

If the user asks for a skill that a hook or CI could enforce, create it and mention that option in one line.

## Writing

Read [references/authoring.md](references/authoring.md) for multi-step workflows, output formats, scripts, reference files, MCP tools, or testing.

- Write in English, except quoted triggers and text whose wording matters.
- `name`: the task in words the user says, such as `write-release-notes` rather than `release`. Codex lists names without descriptions by default. Do not rename existing skills just to match.
- `description`: what it does and when to use it, with key terms. If another skill is similar, say what to leave to it. Quote fixed triggers verbatim, such as `'日本語で'`.
- Body: only what agents do not know, mainly decision criteria and boundaries. Link to primary sources; leave mechanically enforceable rules to lint, types, or hooks.
- Move situational details to `references/`, and say in `SKILL.md` when to read each file.
- Script whatever a script can do reliably, such as checks; leave judgment to the agent.
- Claude Code, Codex, and Antigravity share these skills, so use only features all three support. For live state, tell the agent to run a command instead of embedding its output.
- Match freedom to risk: exact commands for fragile steps, general direction elsewhere.
- Give one default, plus an exception if needed.
- State each rule once, with one term per concept.
- When editing, remove outdated text and obsolete triggers before adding.

## Check

Do this after every creation or edit, and when asked to check a skill.

1. Run `python3 <this-skill-dir>/scripts/check_skill.py <skill-dir>...`. It checks the mechanical rules, so those are not repeated here. Fix errors, except untracked files (see Registering in the dotfiles); weigh warnings.
2. Check the rest by reading: the rules above, whether commands exist, missing triggers, and repetition or conflicts across skills.
3. If descriptions are cut off in the skill list, shorten them before disabling unused skills.

Report each problem in one line with a proposed fix. Fix in-scope problems on an edit request; only report on a check-only request.

## Registering in the dotfiles

Paths are relative to `~/dotfiles`. Edit the source there, not the installed Nix store copy. Changes apply only after the user rebuilds.

- Local skill: follow `agents/skills/README.md`. Update its row there when adding, renaming, or removing a skill, or changing its purpose or triggers.
- External skill: pin the source per `agents/skill-sources/README.md`, select it in `.config/nix/home/common/agent-skills.nix`, and adjust it with `transform` there.
- Rename or removal: update every reference across the repository.
- Ask the user to stage untracked files, including new manifests in `agents/skill-sources/sources/`.
