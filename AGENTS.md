# Repository Guidelines

## Project Structure & Module Organization
This repository stores macOS, native NixOS, and NixOS-WSL dotfiles and agent-related helpers.

- `.config/nix/`: nix-darwin/NixOS and Home Manager modules, overlays, and secrets wiring.
- `.config/nvim/`: Neovim configuration, plugins, LSP setup, snippets, and the generated `nvimx-lock/`.
- `.config/wezterm/`, `.config/fish/`, `.config/ghostty/`, `.config/yazi/`: per-app configuration.
- `agents/`: shared agent instructions and guides, plus per-agent configuration (`omp/`, `codex/`, `t3code/`).
- `agents/skills/`: local agent skills and scripts, shared by Claude Code, Codex, and other agents.
- `agents/skill-sources/`: pinned sources and lock for external agent skills.
- `.github/`: CI workflows and repo automation.
- `scripts/`: standalone helper scripts.

Keep changes in the smallest relevant module and preserve the existing split between system, user, and app-specific config.

## Build, Test, and Development Commands
This repo is validated through Nix and a few config-specific checks.

- `nix flake check`: evaluates the flake and runs available checks.
- `nix build .#darwinConfigurations.suzuMac.system`: builds the macOS system target used by CI.
- `nix build .#nixosConfigurations.suzu.config.system.build.toplevel`: builds the native NixOS system target used by CI.
- `nvimx-lock`: regenerates `.config/nvim/nvimx-lock/` after adding or removing a Neovim plugin. Renovate updates existing plugins.
- `nix build .#nixosConfigurations.suzu.config.home-manager.users.suzu.programs.nvimx.env.check`: starts Neovim headlessly and loads every plugin.

## Coding Style & Naming Conventions
- Prefer existing Nix and Lua style in the file being edited.
- Use 2-space indentation in Nix and Lua files unless the surrounding code already differs.
- Name new modules by tool or feature, for example `.config/nix/home/common/programs/direnv.nix` or `.config/nvim/lua/plugins/git/gitsigns.lua`.
- Keep comments brief and practical. Avoid broad refactors or unrelated cleanup.

## Testing Guidelines
There is no dedicated unit-test suite. Verify changes with the narrowest command that exercises the touched area.

- Nix changes: `nix flake check` or the relevant macOS, native NixOS, or WSL `nix build` target.
- Neovim changes: run the Neovim check above.
- WezTerm changes: rely on the `wezterm-linter` workflow pattern when touching `.config/wezterm/**`.

## Commit & Pull Request Guidelines
Recent commits use short emoji-prefixed Conventional Commit style, often with a scope, for example `✨ feat(nvim): ...` or `🔧 chore(nix): ...`.

- Keep commit messages focused and descriptive.
- Run commits with hooks enabled. Bypassing hooks with `--no-verify`, `SKIP`, or a `core.hooksPath` override requires explicit user approval for that bypass.
- If a hook fails, stop the commit and report the cause and output; resolve it within the authorized scope or ask the user how to proceed.
- PRs should explain what changed, why it changed, and how it was verified.
- Include screenshots only for visible UI or terminal presentation changes.

## Security & Configuration Tips
- Never commit or inspect `.config/nix/secrets/secrets.yaml` unless absolutely necessary.
- Be careful with out-of-store symlinks and local-path assumptions in the Nix config.
- Avoid touching unrelated files, especially generated backups and lockfiles, unless the change requires it.

## Agent skills

- Before adding, editing, renaming, or removing a skill, even for a one-line change, invoke the `write-skills` skill and finish its check. Having read its `SKILL.md` earlier does not count as invoking it.
- When adding, removing, or renaming a local skill under `agents/skills/`, or changing its purpose or activation conditions, update `agents/skills/README.md` in the same change so the skill list and descriptions remain accurate.

### Issue tracker

Issues and PRDs are tracked in this repository's GitHub Issues. See `docs/agents/issue-tracker.md`.

### Domain docs

This is a single-context repository. See `docs/agents/domain.md`.
