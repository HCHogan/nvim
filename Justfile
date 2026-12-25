# Run the wrapped full (dev) Neovim
run *args:
    nix run . -- {{args}}

# Run live dev Neovim pointing at the repo root (edits take effect immediately)
dev *args:
    nix run .#nvim-dev -- {{args}}

# Regenerate lua/plugins_lock.lua from nix/plugins.nix
lock:
    nix run .#gen-lock

# Build default and vscode variants
build-all:
    nix build .#default .#vscode --no-link

# Run flake checks + Nix formatting/deadnix lint
check:
    nix flake check
    alejandra --check flake.nix nix/
    deadnix --fail flake.nix nix/

# Run headless smoke tests on Nix-wrapped default and vscode variants
test:
    nix run . -- --headless -c 'luafile tests/smoke.lua'
    nix run .#vscode -- --headless -c 'luafile tests/smoke.lua'

# Run headless smoke tests on the standalone non-Nix (vim.pack) path
test-non-nix:
    bash tests/non-nix.sh

# Format Nix and Lua files
fmt:
    alejandra flake.nix nix/
    stylua init.lua lua/ after/

# Update flake.lock and refresh plugins_lock.lua
up:
    nix flake update
    nix run .#gen-lock
