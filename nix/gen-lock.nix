{pkgs}: let
  inherit (pkgs) lib;
  pluginTable = import ./plugins.nix {inherit pkgs;};

  # Extract { src, version } from a nixpkgs vim plugin derivation.
  extractSource = p: let
    src = p.src or {};
    rawGitUrl = src.gitRepoUrl or null;
    rawUrl = src.url or null;
    archiveMatch =
      if rawUrl != null
      then builtins.match "^(https://[^/]+/[^/]+/[^/]+)/archive/(refs/tags/)?([^/]+)\\.(zip|tar\\.gz)$" rawUrl
      else null;
  in
    if rawGitUrl != null
    then {
      src = lib.removeSuffix "/" (lib.removeSuffix ".git" rawGitUrl);
      version =
        if (src.tag or null) != null
        then src.tag
        else lib.removePrefix "refs/tags/" src.rev;
    }
    else if archiveMatch != null
    then {
      src = builtins.elemAt archiveMatch 0;
      version = builtins.elemAt archiveMatch 2;
    }
    else throw "gen-lock: cannot extract git src/version for plugin '${p.pname or p.name or "unknown"}'";

  # Walk a plugin and its transitive dependencies (deduplicated later).
  collectWithDeps = group: entry: let
    p = entry.pkg;
    deps = map (dep: {
      name = dep.pname or dep.name;
      info = extractSource dep;
      inherit group;
      lazy = false;
      vscodeEager = entry.vscodeEager;
    }) (p.dependencies or []);
  in
    lib.optionals (!entry.skipNonNix) (
      [
        {
          name = p.pname or p.name;
          info = extractSource p;
          inherit group;
          lazy = entry.optional;
          vscodeEager = entry.vscodeEager;
        }
      ]
      ++ deps
    );

  # Order matters for deduplication: earlier groups (core < terminal < dev) win.
  rawEntries =
    [
      {
        name = "nvim-treesitter";
        info = extractSource pkgs.vimPlugins.nvim-treesitter;
        group = "core";
        lazy = false;
        vscodeEager = true;
      }
    ]
    ++ lib.concatMap (collectWithDeps "core") pluginTable.core
    ++ lib.concatMap (collectWithDeps "terminal") pluginTable.sharedDeps
    ++ lib.concatMap (collectWithDeps "terminal") pluginTable.terminal
    ++ lib.concatMap (collectWithDeps "dev") pluginTable.dev;

  # Deduplicate by name, preserving first (most broadly-needed) group.
  deduped =
    builtins.foldl'
    (acc: item:
      if acc ? ${item.name}
      then acc
      else acc // {${item.name} = item;})
    {}
    rawEntries;

  sortedNames = lib.sort (a: b: a < b) (builtins.attrNames deduped);

  formatEntry = name: let
    item = deduped.${name};
  in ''
    {
      name = ${builtins.toJSON item.name},
      src = ${builtins.toJSON item.info.src},
      version = ${builtins.toJSON item.info.version},
      group = ${builtins.toJSON item.group},
      lazy = ${lib.boolToString item.lazy},
      vscode_eager = ${lib.boolToString item.vscodeEager},
    },'';

  generatedLua = ''
    -- Auto-generated from nix/plugins.nix by `just lock` (nix run .#gen-lock).
    -- Do not edit manually; used by vim.pack.add() on non-Nix machines.
    return {
    ${lib.concatMapStringsSep "\n" (n: "  " + lib.replaceStrings ["\n"] ["\n  "] (formatEntry n)) sortedNames}
    }
  '';

  generatedFile = pkgs.writeText "plugins_lock.lua" generatedLua;
in {
  inherit generatedFile;

  script = pkgs.writeShellScriptBin "gen-nvim-lock" ''
    set -euo pipefail
    out="''${1:-lua/plugins_lock.lua}"
    mkdir -p "$(dirname "$out")"
    cp -f "${generatedFile}" "$out"
    chmod 644 "$out"
    echo "Wrote $out ($(grep -c 'name =' "$out") plugins)"
  '';

  check = pkgs.runCommand "check-plugins-lock" {} ''
    if ! diff -u "${../lua/plugins_lock.lua}" "${generatedFile}"; then
      echo ""
      echo "lua/plugins_lock.lua is out of date. Run 'just lock' (nix run .#gen-lock)." >&2
      exit 1
    fi
    touch "$out"
  '';
}
