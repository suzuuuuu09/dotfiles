# Load Neovim plugins with lazy.nvim and build them with nvimx

Declare Neovim plugins as lazy.nvim specs, and use [nvimx](https://github.com/myuron/nvimx) to pin them in `.config/nvim/nvimx-lock/` and build them with Nix. lazy.nvim still handles lazy loading at runtime, but no longer clones or updates plugins.

This supersedes the earlier decision to pin plugins in `lazy-lock.json` and keep them out of Nix. That decision assumed that managing plugins as Nix packages would disconnect them from lazy loading and the update workflow. nvimx evaluates the existing specs, so lazy loading is unchanged.

The Lua configuration stays an out-of-store symlink ([ADR 0001](0001-use-out-of-store-symlinks.md)), so `programs.nvimx.manageConfig` is disabled. Changing the set of plugins or their versions requires applying the Nix configuration. Renovate selects plugin commits in `plugins.json` and a post-upgrade script regenerates the rest of `nvimx-lock/` ([ADR 0015](0015-pin-and-automate-dependency-updates.md)). CI loads every plugin in a headless Neovim built from the lock.
