# Hank's Neovim Config

Nix-packaged Neovim configuration with pure Lua config at the repository root and a standalone `vim.pack` fallback for non-Nix machines.

- **No bundled LSPs/formatters/linters**: when the first buffer is read or created, every server whose executable is found on `PATH` (project devshell > user profile > system) is enabled. `PATH` is checked only then: a devshell entered after Neovim started needs a restart.
- **Two variants** from one Lua tree:
  - `packages.<system>.default`: full terminal editing, language plugins (Rust, Haskell, Lean, Java, Agda, Typst, etc.), DAP, and 49 Treesitter grammars.
  - `packages.<system>.vscode`: minimal VS Code embedded instance (`lua/core/` + `lua/vscode/`).
  - `packages.<system>.nvim-dev`: live development wrapper reading the repo root directly (no rebuild needed when editing Lua).
- **Non-Nix fallback**: `just lock` (`nix run .#gen-lock`) exports [`lua/plugins_lock.lua`](./lua/plugins_lock.lua) from [`nix/plugins.nix`](./nix/plugins.nix). Clone directly to `~/.config/nvim` on a non-Nix machine and `init.lua` will bootstrap the same pinned plugins via `vim.pack.add()`.

## Commands

```sh
just run        # run the wrapped Neovim (nix run .)
just dev        # run nvim-dev against the repo root directly (instant Lua edits)
just lock       # regenerate lua/plugins_lock.lua from nix/plugins.nix
just build-all  # build default and vscode variants
just check      # nix flake check + alejandra + deadnix
just test       # headless smoke tests on Nix default and vscode variants
just test-non-nix # end-to-end smoke test of the standalone vim.pack path
just up         # flake update + regenerate plugins_lock.lua
```

## Non-Nix Machine Setup

```sh
git clone https://github.com/HCHogan/nvim ~/.config/nvim
nvim  # auto-installs pinned plugins via vim.pack
```

To sync plugins after `git pull` (Neovim 0.13+; on 0.12 run `:lua vim.pack.update()`):

```vim
:packupdate
```
