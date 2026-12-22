# Repository Guidelines

## Project Structure & Module Organization
This directory contains Nix-based macOS, native NixOS, WSL, and Home Manager configuration fragments.

- `hosts/`: machine-specific system entrypoints for macOS, native NixOS, and WSL.
- `home/common/`: shared Home Manager settings used across supported targets.
- `home/darwin/`: macOS-specific Home Manager settings and macOS system modules. `default.nix` is the nix-darwin entrypoint and `home.nix` is the Home Manager entrypoint.
- `home/os/`: native NixOS-specific Home Manager settings.
- `home/wsl/`: WSL-specific Home Manager settings.
- `overlays/`: custom package overlays for local package tweaks.
- `secrets/`: SOPS-managed secret material. Do not inspect or edit secrets unless required.

Keep changes local to the relevant module and preserve the existing split between system, user, and overlay logic.

## Build, Test, and Development Commands
This repo is usually applied through the parent dotfiles flake.

- `nix flake check`: evaluate the flake and run available checks.
- `nix build .#nixosConfigurations.suzu.config.system.build.toplevel`: build the native NixOS system target.
- `nh home switch`, `nh darwin switch`, or `nh os switch`: activate Home Manager, nix-darwin, or NixOS, depending on the target.
- `darwin-rebuild switch`: apply macOS system changes when not using `nh`.

Use the smallest command that exercises the area you changed.

## Coding Style & Naming Conventions
- Prefer Nix attrsets with short, explicit imports.
- Keep function arguments vertically aligned, matching existing files.
- Use 2-space indentation and trailing semicolons where required by Nix syntax.
- Name new modules by feature or tool, for example `home/common/programs/direnv.nix`.
- Keep comments brief and practical; existing Japanese comments may be preserved.

## Testing Guidelines
There is no dedicated unit-test suite here. Verify changes by evaluating the affected Nix modules and building the target configuration.

- Prefer `nix flake check` for broad validation.
- For targeted changes, build the affected target. Run an activation command only when the user explicitly asks, because it changes the running system.

## Commit & Pull Request Guidelines
Recent commits use emoji-prefixed Conventional Commit style with short Japanese summaries, often with a scope, for example `✨ feat(nix): ...` or `🔧 chore(nix): ...`.

- Keep commits focused and descriptive.
- PRs should explain what changed, why it changed, and any activation or migration steps.
- Include screenshots only when the change affects visible UI or terminal presentation.

## Security & Configuration Tips
- Never commit or print secret values from `secrets/secrets.yaml`.
- Preserve `nix.conf` settings for flakes and trusted caches unless there is a clear reason to change them.
- Be careful with out-of-store symlinks in `home/common/dotfiles.nix`; they depend on the local dotfiles checkout path.
