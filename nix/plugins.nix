{pkgs}: let
  vp = pkgs.vimPlugins;

  nvim-osc7577 = pkgs.vimUtils.buildVimPlugin {
    pname = "nvim-osc7577";
    version = "0-unstable-2026-11-26";
    src = pkgs.fetchFromGitHub {
      owner = "jeffrom";
      repo = "nvim-osc7577";
      rev = "fed5752f1249723f73495e7fc36ae6feff011002";
      hash = "sha256-MDeYcc+/dZai8I1fmfPH7/2V6NqbQKvxvcW7CzSwieU=";
    };
    meta.homepage = "https://github.com/jeffrom/nvim-osc7577";
  };

  smart-splits-backend-rex = pkgs.vimUtils.buildVimPlugin {
    pname = "smart-splits-backend-rex";
    version = "0.0.7";
    src = pkgs.fetchFromGitHub {
      owner = "rawnly";
      repo = "smart-splits-backend-rex";
      tag = "0.0.7";
      hash = "sha256-omTdKesWZbTK/qE6lICM0s67+/xMGe5iehu/MZKWvqo=";
    };
    meta.homepage = "https://github.com/rawnly/smart-splits-backend-rex";
  };

  # 1.11.0 is the first to configure emmylua_ls; nixpkgs has an older commit.
  # Go back to vp.lazydev-nvim once it has caught up.
  lazydev-nvim = vp.lazydev-nvim.overrideAttrs {
    version = "1.11.0";
    src = pkgs.fetchFromGitHub {
      owner = "folke";
      repo = "lazydev.nvim";
      tag = "v1.11.0";
      hash = "sha256-QjcIQxkAOotMKaTS2fOG8P5V+XPYaFx/uG5bER79CTI=";
    };
  };

  grammarNames = [
    # Neovim core & UI plugins (noice / render-markdown)
    "c"
    "lua"
    "luadoc"
    "luap"
    "markdown"
    "markdown_inline"
    "printf"
    "query"
    "regex"
    "vim"
    "vimdoc"

    # Config, data & git
    "diff"
    "dockerfile"
    "git_config"
    "git_rebase"
    "gitattributes"
    "gitcommit"
    "gitignore"
    "ini"
    "json"
    "json5"
    "just"
    "nix"
    "toml"
    "xml"
    "yaml"

    # Languages
    "agda"
    "bash"
    "cmake"
    "cpp"
    "css"
    "elm"
    "glsl"
    "go"
    "haskell"
    "html"
    "java"
    "javascript"
    "latex"
    "make"
    "mermaid"
    "ocaml"
    "python"
    "rust"
    "scss"
    "sql"
    "swift"
    "tsx"
    "typescript"
    "typst"
    "zig"
  ];

  # nixpkgs ships tree-sitter-lean without queries; pair it with lean.nvim's queries
  # so ```lean blocks highlight in Markdown even before lean.nvim lazy-loads.
  leanGrammar =
    pkgs.runCommand "tree-sitter-lean" {
      passthru = {
        inherit (pkgs.tree-sitter-grammars.tree-sitter-lean) language version;
      };
    } ''
      mkdir -p $out
      ln -s ${pkgs.tree-sitter-grammars.tree-sitter-lean}/parser $out/parser
      ln -s ${vp.lean-nvim}/queries/lean $out/queries
    '';

  mkTreesitter = names:
    vp.nvim-treesitter.withPlugins (p: (map (n: p.${n}) names) ++ [leanGrammar]);

  # Entry shape:
  #   pkg:          vim plugin derivation
  #   optional:     true -> installed in opt/ for lz.n lazy loading (in terminal/dev)
  #   vscodeEager:  true -> installed in start/ when building the vscode variant
  #   skipNonNix:   true -> excluded from plugins_lock.lua (needs native/Haskell toolchain)
  entry = pkg: extra:
    {
      inherit pkg;
      optional = false;
      vscodeEager = false;
      skipNonNix = false;
    }
    // extra;
in {
  inherit grammarNames mkTreesitter;

  # Dependencies shared by lazy plugins; kept in start/ so lz.n packadd never misses them.
  sharedDeps = [
    (entry vp.plenary-nvim {})
    (entry vp.nui-nvim {})
  ];

  # Loaded by both default and vscode variants.
  core = [
    (entry vp.mini-nvim {})
    (entry vp.flash-nvim {
      optional = true;
      vscodeEager = true;
    })
    (entry vp.nvim-treesitter-textobjects {
      optional = true;
      vscodeEager = true;
    })
  ];

  # Loaded by the default terminal variant.
  terminal = [
    (entry vp.lz-n {})
    (entry vp.nvim-lspconfig {})
    (entry vp.vim-sleuth {})
    (entry vp.snacks-nvim {})
    (entry vp.friendly-snippets {})
    (entry vp.evergarden-nvim {})
    (entry nvim-osc7577 {})

    (entry vp.rustaceanvim {})
    (entry vp.haskell-tools-nvim {})
    (entry vp.cornelis {skipNonNix = true;})

    (entry vp.blink-cmp {optional = true;})
    (entry vp.nvim-jdtls {optional = true;})
    (entry vp.nvim-dap {optional = true;})
    (entry vp.nvim-dap-ui {optional = true;})
    (entry vp.blink-compat {optional = true;})
    (entry vp.cmp-dap {optional = true;})
    (entry vp.nvim-lint {optional = true;})
    (entry vp.noice-nvim {optional = true;})
    (entry vp.smart-splits-nvim {optional = true;})
    (entry smart-splits-backend-rex {optional = true;})
    (entry vp.which-key-nvim {optional = true;})
    (entry vp.gitsigns-nvim {optional = true;})
    (entry vp.diffbandit-nvim {optional = true;})
    (entry vp.conform-nvim {optional = true;})
    (entry vp.dropbar-nvim {optional = true;})
    (entry vp.telescope-fzf-native-nvim {
      optional = true;
      skipNonNix = true;
    })
    (entry vp.render-markdown-nvim {optional = true;})
    (entry vp.todo-comments-nvim {optional = true;})
    (entry vp.nvim-highlight-colors {optional = true;})
    (entry lazydev-nvim {optional = true;})
    (entry vp.lean-nvim {optional = true;})
    (entry vp.codesnap-nvim {
      optional = true;
      skipNonNix = true;
    })
    (entry vp.nvim-ts-autotag {optional = true;})
    (entry vp.package-info-nvim {optional = true;})
  ];
}
