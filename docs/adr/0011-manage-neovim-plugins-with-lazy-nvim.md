# Load Neovim plugins with lazy.nvim and build them with nvimx

Declare Neovim plugins as lazy.nvim specs, and use [nvimx](https://github.com/myuron/nvimx) to pin them in `.config/nvim/nvimx-lock/` and build them with Nix. lazy.nvim still handles lazy loading at runtime, but no longer clones or updates plugins.

This supersedes the earlier decision to pin plugins in `lazy-lock.json` and keep them out of Nix. That decision assumed that managing plugins as Nix packages would disconnect them from lazy loading and the update workflow. nvimx evaluates the existing specs, so lazy loading is unchanged and updates remain a single command.

The Lua configuration stays an out-of-store symlink ([ADR 0001](0001-use-out-of-store-symlinks.md)), so `programs.nvimx.manageConfig` is disabled. Changing the set of plugins or their versions requires applying the Nix configuration. Renovate does not update `nvimx-lock/`, because its `flake.lock` must stay consistent with `plugins.json`. CI loads every plugin in a headless Neovim built from the lock.
