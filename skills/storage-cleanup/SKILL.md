---
name: storage-cleanup
description: Inspect or clean shared caches for uv, pnpm, npm, Cargo, Bun, Homebrew and Xcode, and check Nix GC.
---

# Storage Cleanup

Measure volume free space and resolve cache paths and sizes. Report scope, re-downloads, and offline or link risks. Preserve project environments and outputs, installed tools, settings, and credentials.

Prefer built-in commands and dry runs. Delete only regenerable caches with approved paths, scope, and method. Defer during conflicting activity. Remeasure the same volume and distinguish actual gain from candidate sizes.

- uv — `uv cache dir`, `uv cache clean [package]`; `uv cache prune` removes dangling cache entries and cached environments.
- pnpm — inspect `pnpm store path` and `~/.config/pnpm/config.yaml` for custom or temporary `storeDir`; prune each active store with `pnpm store prune --store-dir <dir>` after removing approved stale `node_modules`. Check `package-manager-store` (pnpm v11+ version downloads controlled by `pmOnFail` / `pnpm_config_pm_on_fail`), metadata caches (`~/Library/Caches/pnpm`, `~/.cache/pnpm`), and legacy stores (`~/Library/pnpm/store`).
- npm — `npm config get cache`, `npm cache clean --force`, plus `~/.npm/_npx` (not cleared by `cache clean`). `npm cache verify` also deletes data.
- Cargo — under `CARGO_HOME` (default `~/.cargo`), delete `registry/cache`, `registry/src`, `git/checkouts`, and `git/db` while preserving `bin/` and config.
- Bun — `bun pm cache`, `bun pm cache prune` if supported (`bun pm cache rm` removes the linked store).
- macOS — clear download archives under `$(brew --cache)`; preview old Cellar versions with `brew cleanup -n` (`brew cleanup` removes installed older versions). Check Xcode's configured Derived Data while preserving archives, simulator data, and runtimes.

With Nix installed, check both user (`org.nix-community.home.nh-clean` / `nh clean user`) and system (`org.nixos.nh-clean` / `nix.gc` / `/nix/var/nix/profiles/system-*`) jobs and generations. Read `programs.nh.clean` in the host's Nix configuration first: some hosts disable the user job on purpose because the system job covers it. Report failed or missed jobs, and report a job as missing only when the configuration enables it. While the store is idle, suggest retries using the job's scope and retention, or manual GC using the user's explicit choices after verifying CLI syntax (`nh clean user` vs `nh clean all`, `--optimise`, `--dry`). The user runs GC.
