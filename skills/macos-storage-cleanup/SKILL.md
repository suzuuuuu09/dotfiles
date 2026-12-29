---
name: macos-storage-cleanup
description: Clean macOS dev caches (uv, pnpm, npm, Cargo, Bun, Homebrew, Xcode), Nix GC, and optional project/app/runtime leftovers. macOS only.
---

# macOS Storage Cleanup

Measure `df -h`, `diskutil apfs list` (Data vs `/nix` `Capacity Consumed`), running procs, sizes. Report paths, sizes, risks (re-download/offline/link/rollback), dry-run/built-in cmds. Delete only approved regenerable paths; defer active writers/GC; keep envs, tools, settings, creds unless expanded. Remeasure same volume: separate per-volume `Capacity Consumed` & container gain from candidate sizes (Nix GC/APFS clones skew totals).

## Shared caches
- **uv**: `uv cache dir`; `uv cache prune|clean [pkg]`.
- **pnpm**: inspect `pnpm store path`, `~/.config/pnpm/config.yaml`, `package-manager-store` dir (warn/keep if offline `pmOnFail` matters), `~/.pnpm-store`, `~/Library/pnpm/store`; `rm -rf ~/Library/Caches/pnpm ~/.cache/pnpm`; verify `pnpm store path --store-dir <dir>` hits existing versioned store before `pnpm store prune --store-dir <dir>`.
- **npm**: `npm cache clean --force` + `rm -rf "$(npm config get cache)/_npx"` (`npm cache verify` deletes, not dry-run).
- **Cargo**: `$CARGO_HOME` (`~/.cargo`) `registry/{cache,src}`, `git/{checkouts,db}`; keep `bin/`, config.
- **Bun**: `bun pm cache`; `bun pm cache prune` if supported (`rm` drops linked store).
- **Brew/Xcode**: `brew cleanup [-n|--prune=all -n]` → `brew cleanup [--prune=all]` (`$(brew --cache)`). Configured Derived Data only; keep archives, simulators, runtimes.
- **Nix user cache**: defer `~/.cache/nix` while `nh`/`nix-store` runs.

## Nix GC
- Read `programs.nh.clean` first; flag `org.nix-community.home.nh-clean` / `org.nixos.nh-clean` / `nix.gc` missing only if enabled.
- Failed `org.nixos.nh-clean` (no logs): inspect `launchctl print` `EnvironmentVariables` (no `HOME` → exit 1); repro non-sudo via `env -i PATH="$PATH" nh clean user --dry` (keeps `nh` on `PATH`).
- Large `/nix`: diff `/nix/var/nix/gcroots/auto/` & stale `~/.local/state/nix/profiles/home-manager-*-link` (`comm -23` on `nix-store -qR` + `nix-store -q --size` vs live profiles); confirm zero refs (profiles/procs/`launchctl`/`lsof`/configs), remove approved user symlinks (dangling `gcroots/auto/*`) before GC.
- Idle store: verify `--help` flags, suggest `--dry` + run matching job scope (`user` / `sudo ... all`) & `extraArgs`. **User runs GC.**

## Beyond shared caches (when asked)
- **Projects**: nested `node_modules`, `.venv`, `target`, `.build`, `Pods`, `dist`; skip `git ls-files`, running dev servers, local data; rerun `pnpm store prune` after pnpm `node_modules`.
- **Apps**: stopped only (or graceful quit + verify exit); if a helper holds open paths (crashpad `Logs`), keep open handles (`lsof`) & clean siblings only. Keep compiled assets (`nvim/treesitter` vs `tree-sitter-*`) & active agent/host procs.
- **Runtimes/`sudo`**: verify `which -a`, `/usr/libexec/java_home -V`, `brew uses --installed`, IDE/config refs first; warn on fallback breaks (keep 1 JDK, or link `$(brew --prefix openjdk)/libexec/openjdk.jdk` into `/Library/Java/JavaVirtualMachines/openjdk.jdk` & verify `java_home` first). User runs `sudo` unless approved.
