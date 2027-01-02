final: _prev: let
  inherit (final) lib;
  mkNeovim = import ./mkNeovim.nix {
    pkgs = final;
    inherit lib;
  };
  pluginTable = import ./plugins.nix {pkgs = final;};

  toPluginSpecs = entries:
    map (e: {
      plugin = e.pkg;
      optional = e.optional;
    })
    entries;

  toVscodeSpecs = entries:
    map (e: {
      plugin = e.pkg;
      optional =
        if e.vscodeEager
        then false
        else e.optional;
    })
    entries;

  vscodeExt = pkg: id: "${pkg}/share/vscode/extensions/${id}";

  devExtraEnv =
    {
      NVIM_JAVA_DEBUG_DIR = "${vscodeExt final.vscode-extensions.vscjava.vscode-java-debug "vscjava.vscode-java-debug"}/server";
      NVIM_JAVA_TEST_DIR = "${vscodeExt final.vscode-extensions.vscjava.vscode-java-test "vscjava.vscode-java-test"}/server";
    }
    // lib.optionalAttrs (!final.stdenv.hostPlatform.isDarwin) {
      NVIM_CODELLDB_PATH = "${vscodeExt final.vscode-extensions.vadimcn.vscode-lldb "vadimcn.vscode-lldb"}/adapter/codelldb";
    };

  tsFull = {
    plugin = pluginTable.mkTreesitter pluginTable.grammarNames;
    optional = false;
  };

  defaultPlugins =
    [tsFull]
    ++ toPluginSpecs (pluginTable.sharedDeps ++ pluginTable.core ++ pluginTable.terminal);

  vscodePlugins =
    [tsFull]
    ++ toVscodeSpecs pluginTable.core;

  # Keep Nix/repo metadata (flake.nix, nix/, Justfile, README.md) out of the Neovim config derivation.
  configDir = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../init.lua
      ../lua
      ../after
      ../snippets
      ../extra
    ];
  };
in {
  hankNvim = {
    default = mkNeovim {
      profile = "default";
      plugins = defaultPlugins;
      inherit configDir;
      extraEnv = devExtraEnv;
      diffbanditPlugin = final.vimPlugins.diffbandit-nvim;
    };

    vscode = mkNeovim {
      profile = "vscode";
      plugins = vscodePlugins;
      inherit configDir;
      withRuby = false;
      withPython3 = false;
      withNodeJs = false;
    };

    dev = mkNeovim {
      profile = "default";
      plugins = defaultPlugins;
      inherit configDir;
      devMode = true;
      extraEnv = devExtraEnv;
      binName = "nvim-dev";
    };
  };
}
