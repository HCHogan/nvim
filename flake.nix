{
  description = "Hank's Neovim 0.13 configuration (Nix-wrapped + pure-Lua fallback via vim.pack)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = {nixpkgs, ...}: let
    systems = [
      "x86_64-linux"
      "aarch64-linux"
      "x86_64-darwin"
      "aarch64-darwin"
    ];
    forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);

    overlay = import ./nix/neovim-overlay.nix;
  in {
    overlays.default = overlay;

    packages = forAllSystems (system: let
      pkgs = import nixpkgs {
        inherit system;
        overlays = [overlay];
      };
    in {
      default = pkgs.hankNvim.default;
      lite = pkgs.hankNvim.lite;
      vscode = pkgs.hankNvim.vscode;
      nvim-dev = pkgs.hankNvim.dev;
    });

    apps = forAllSystems (system: let
      pkgs = import nixpkgs {
        inherit system;
        overlays = [overlay];
      };
      genLock = import ./nix/gen-lock.nix {inherit pkgs;};
    in {
      default = {
        type = "app";
        program = "${pkgs.hankNvim.default}/bin/nvim";
      };
      gen-lock = {
        type = "app";
        program = "${genLock.script}/bin/gen-nvim-lock";
      };
    });

    checks = forAllSystems (system: let
      pkgs = import nixpkgs {
        inherit system;
        overlays = [overlay];
      };
      genLock = import ./nix/gen-lock.nix {inherit pkgs;};
    in {
      plugins-lock = genLock.check;
    });

    devShells = forAllSystems (system: let
      pkgs = import nixpkgs {
        inherit system;
        overlays = [overlay];
      };
      pluginTable = import ./nix/plugins.nix {inherit pkgs;};
      allPluginPaths = map (e: "${e.pkg}") (
        pluginTable.core
        ++ pluginTable.terminal
        ++ pluginTable.dev
        ++ pluginTable.sharedDeps
      );
      luarc = pkgs.writeText "luarc.json" (builtins.toJSON {
        "$schema" = "https://raw.githubusercontent.com/LuaLS/vscode-lua/master/setting/schema.json";
        runtime = {
          version = "LuaJIT";
          path = [
            "lua/?.lua"
            "lua/?/init.lua"
          ];
        };
        diagnostics.globals = ["vim"];
        workspace = {
          checkThirdParty = false;
          library =
            [
              "${pkgs.neovim-unwrapped}/share/nvim/runtime/lua"
              "\${3rd}/luv/library"
            ]
            ++ map (p: "${p}/lua") allPluginPaths;
        };
      });
    in {
      default = pkgs.mkShell {
        packages = [
          pkgs.hankNvim.dev
          pkgs.lua-language-server
          pkgs.stylua
          pkgs.alejandra
          pkgs.deadnix
          pkgs.just
        ];
        shellHook = ''
          ln -sf ${luarc} .luarc.json
        '';
      };
    });

    formatter = forAllSystems (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in
      pkgs.writeShellApplication {
        name = "alejandra-fmt";
        runtimeInputs = [pkgs.alejandra];
        text = ''
          if [ $# -eq 0 ]; then
            exec alejandra .
          else
            exec alejandra "$@"
          fi
        '';
      });
  };
}
