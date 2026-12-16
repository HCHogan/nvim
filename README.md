# Hank's Neovim 0.13 Config

Nix-packaged Neovim 0.13 configuration with pure Lua config at the repository root and a standalone `vim.pack` fallback for non-Nix machines.

- **No bundled LSPs/formatters/linters**: every server is enabled on `VimEnter` only when its executable is found on `PATH` (project devshell > user profile > system).
- **Three variants** from one Lua tree:
  - `packages.<system>.default` (`dev`): full editing, language plugins (Rust, Haskell, Lean, Java, Agda, Typst, etc.), DAP, and ~50 Treesitter grammars.
  - `packages.<system>.lite` (`lite`): terminal editing + core config grammars (13 languages), without heavy dev plugins.
  - `packages.<system>.vscode` (`vscode`): minimal VS Code embedded instance (`lua/core/` + `lua/vscode/`).
  - `packages.<system>.nvim-dev`: live development wrapper reading the repo root directly (no rebuild needed when editing Lua).
- **Non-Nix fallback**: `just lock` (`nix run .#gen-lock`) exports [`lua/plugins_lock.lua`](./lua/plugins_lock.lua) from [`nix/plugins.nix`](./nix/plugins.nix). Clone directly to `~/.config/nvim` on any Neovim 0.12/0.13 machine without Nix and `init.lua` will bootstrap the same pinned plugins via `vim.pack.add()`.

## Commands

```sh
just run        # run the wrapped dev Neovim (nix run .)
just dev        # run nvim-dev against the repo root directly (instant Lua edits)
just lock       # regenerate lua/plugins_lock.lua from nix/plugins.nix
just build-all  # build default, lite, and vscode variants
just check      # nix flake check + alejandra + deadnix
just up         # flake update + regenerate plugins_lock.lua
```

## Non-Nix Machine Setup

```sh
git clone https://github.com/HCHogan/nvim ~/.config/nvim
nvim  # auto-installs pinned lite plugins via vim.pack (set NVIM_PROFILE=dev for dev plugins)
```

To sync plugins after `git pull`:

```vim
:lua vim.pack.update(nil, { target = 'lockfile' })
```
