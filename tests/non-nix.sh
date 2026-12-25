#!/usr/bin/env bash
# End-to-end test of the standalone non-Nix (`vim.pack`) bootstrap path using
# an isolated XDG environment and an unwrapped `nvim` binary.
#
# Optional env vars:
#   NVIM_BIN          Path to a bare (non-Nix-wrapped) nvim binary.
#                     Defaults to `nixpkgs#neovim-unwrapped` from this flake.
#   NON_NIX_DATA_DIR  Persistent XDG_DATA_HOME directory (used by CI cache).
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

if [[ -z "${NVIM_BIN:-}" ]]; then
  nvim_pkg="$(nix build --no-link --print-out-paths --inputs-from . nixpkgs#neovim-unwrapped)"
  NVIM_BIN="$nvim_pkg/bin/nvim"
fi

tmp="$(mktemp -d)"
cleanup() {
  rm -rf "$tmp" 2>/dev/null || {
    sleep 1
    rm -rf "$tmp" 2>/dev/null || true
  }
}
trap cleanup EXIT

mkdir -p "$tmp/config" "$tmp/state" "$tmp/cache"
ln -s "$repo_root" "$tmp/config/nvim"

export XDG_CONFIG_HOME="$tmp/config"
export XDG_DATA_HOME="${NON_NIX_DATA_DIR:-$tmp/data}"
export XDG_STATE_HOME="$tmp/state"
export XDG_CACHE_HOME="$tmp/cache"
mkdir -p "$XDG_DATA_HOME"

echo "Testing non-Nix bootstrap with: $NVIM_BIN ($("$NVIM_BIN" --version | head -n 1))"

echo "==> non-Nix default profile"
"$NVIM_BIN" --headless -c "luafile $repo_root/tests/smoke.lua"

echo "==> non-Nix vscode profile"
"$NVIM_BIN" --headless --cmd "let g:vscode = 1" -c "luafile $repo_root/tests/smoke.lua"
