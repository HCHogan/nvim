# AGENTS.md

Hank's Neovim configuration (`HCHogan/nvim`). `README.md` is a symlink to this file.

## Architecture

One Lua tree powers two runtimes and two profiles:

- **Nix** (`vim.g.nix_managed = true`): `nix/mkNeovim.nix` strips `~/.config/nvim` from `rtp`, embeds `init.lua`, `lua/`, `after/`, `snippets/`, and `extra/` via `lib.fileset.unions`, and wires plugins into `start/` and `opt/`.
- **Non-Nix** (`vim.g.nix_managed` unset): `init.lua` installs pinned plugins from `lua/plugins_lock.lua` via `vim.pack.add()`, storing the lockfile at `stdpath("state")/nvim-pack-lock.json`.
- **Profiles**: `default` (full terminal config + 49 Treesitter grammars) and `vscode` (`lua/core/` + `lua/vscode/` + grammars).
- **Flake outputs**: `packages.<system>.{default,vscode,nvim-dev}` (`default` exposes `passthru.snippets` for `nix-config`), `apps.<system>.gen-lock`, and `checks.<system>.plugins-lock`.

## Layout

```text
flake.nix                  # nixpkgs-unstable input & flake outputs
Justfile                   # run, dev, lock, build-all, check, fmt, test, test-non-nix, up
nix/
  plugins.nix              # plugin & Treesitter grammar list (source of truth)
  neovim-overlay.nix       # default / vscode / nvim-dev assembly
  mkNeovim.nix             # wrapNeovimUnstable wrapper (hermetic & live dev)
  gen-lock.nix             # generates and checks lua/plugins_lock.lua
init.lua                   # entry point + non-Nix vim.pack bootstrap
lua/
  plugins_lock.lua         # generated from nix/plugins.nix
  core/                    # shared options, flash/textobjects keymaps, mini.surround
  vscode/init.lua          # VS Code action keymaps
  terminal/                # terminal options, autocmds, keymaps, treesitter, lsp, lang, java, dap
    plugins/               # snacks, mini, blink, lazy (lz.n specs + which-key)
after/ftplugin/*.lua       # per-filetype indentation (vim.bo.*)
snippets/                  # VS Code-format snippets
extra/biome.json           # fallback Biome config
tests/                     # smoke.lua (shared) & non-nix.sh (isolated XDG vim.pack test)
.github/workflows/         # ci.yml (push/PR) & update-nixpkgs.yml (nightly 17:23 UTC)
```

## Current State

- **Plugins & lockfile**: `lua/plugins_lock.lua` is generated from `nix/plugins.nix` and verified by `checks.<system>.plugins-lock`. Native-build plugins (`codesnap.nvim`, `cornelis`, `telescope-fzf-native.nvim`) have `skipNonNix = true` and are Nix-only.
- **Lazy loading**: `lz.n` loads `opt/` plugins; `plenary.nvim` and `nui.nvim` live in `start/` (`sharedDeps`); keymaps targeting lazy plugins call `lz.n.trigger_load()`.
- **External tools**: zero bundled LSPs, formatters, or linters. `lua/terminal/lsp.lua` loads on the first buffer (`BufReadPre`/`BufNewFile`/`FileType`), merges minimal overrides onto `nvim-lspconfig` defaults, and enables servers found on `PATH`.
- **Keymap layout (`timeoutlen = 300`)**: `mini.surround` uses `ys`/`ds`/`cs` (Visual `gs`) to keep `s` for `flash.nvim`; built-in `gr*` mappings are deleted for `gr`/`gi`; GitHub pickers live under `<leader>fg*` (`<leader>fgp`, `<leader>fgi`) so `<leader>g` (Lazygit) fires immediately.
- **Neovim compatibility**: supports Neovim 0.12+ (0.13 recommended). Buffer-local keymaps select `buf` on 0.13+ and `buffer` on 0.12; `vim.o.packlockfile` is `pcall`-guarded; `vim.hl.hl_op` falls back to `vim.hl.on_yank`.
- **Diagnostics**: the Lua tree is clean under `emmylua_ls` (0 diagnostics), using `vim.bo`/`vim.o` for scalars, explicit `local` requires, and `missing-fields` disabled on `emmylua_ls`.
- **Theme & UI**: `evergarden` switches between `winter` (dark) and `summer` (light) on OSC 11 `TermResponse`; `snacks.explorer` uses a custom formatter (root header bar, flush top level, `SnacksPickerTree` guides for depth ≥ 2, right-aligned `diagnostics -> git -> chevron`); `snacks.image` renders LaTeX with `newcomputermodern` + `xeCJK` (`mlmodern` fallback on non-XeTeX), skips inline math inside Markdown `pipe_table`s (auto-hover on `CursorMoved`), and `render-markdown.nvim` disables its own `latex` renderer; `dropbar.nvim` (`<leader>;`, `[;`, `];`) uses `telescope-fzf-native.nvim` on Nix.
- **Temporary upstream pins**: `lazydev-nvim` is pinned to `v1.11.0` in `nix/plugins.nix` (`emmylua_ls` support); `tailwindcss` has a custom `root_dir` in `lua/terminal/lsp.lua` omitting the `.git` fallback (`nvim-lspconfig#4618`).

## Commands

```sh
just run           # run wrapped default Neovim
just dev           # run nvim-dev against repo root directly
just lock          # regenerate lua/plugins_lock.lua from nix/plugins.nix
just build-all     # build default and vscode variants
just check         # nix flake check + alejandra --check + deadnix --fail
just fmt           # format Nix (alejandra) and Lua (stylua)
just test          # headless smoke tests on Nix default and vscode variants
just test-non-nix  # end-to-end smoke test of standalone vim.pack bootstrap
just up            # nix flake update + regenerate lua/plugins_lock.lua
```

## Non-Nix Setup

Requires Neovim 0.12+ and `git` (optional: `tree-sitter` CLI for on-demand parser installs):

```sh
git clone https://github.com/HCHogan/nvim ~/.config/nvim && nvim
```

Sync plugins after `git pull`: `:packupdate` (0.13+) or `:lua vim.pack.update()` (0.12); prune removed plugins in terminal `nvim` with `:packdel ++all`.
