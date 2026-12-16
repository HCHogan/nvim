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

  # Lite hosts carry grammars for config editing; dev and vscode get the full set.
  liteGrammarNames = [
    "bash"
    "c"
    "cpp"
    "json"
    "lua"
    "markdown"
    "markdown_inline"
    "nix"
    "regex"
    "toml"
    "vim"
    "vimdoc"
    "yaml"
  ];

  fullGrammarNames = [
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
    "ocaml"
    "python"
    "rust"
    "scss"
    "sql"
    "swift"
    "tsx"
    "typescript"
    "typst"
  ];

  mkTreesitter = names:
    vp.nvim-treesitter.withPlugins (p: map (n: p.${n}) names);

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
  inherit liteGrammarNames fullGrammarNames mkTreesitter;

  # Dependencies shared by lazy plugins; kept in start/ so lz.n packadd never misses them.
  sharedDeps = [
    (entry vp.plenary-nvim {})
    (entry vp.nui-nvim {})
  ];

  # Loaded by all three variants (default, lite, vscode).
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

  # Loaded by lite and default (terminal UI, editing, LSP, completion, formatting).
  terminal = [
    (entry vp.lz-n {})
    (entry vp.nvim-lspconfig {})
    (entry vp.vim-sleuth {})
    (entry vp.snacks-nvim {})
    (entry vp.friendly-snippets {})
    (entry vp.blink-cmp {})
    (entry vp.evergarden-nvim {})
    (entry nvim-osc7577 {})

    (entry vp.noice-nvim {optional = true;})
    (entry vp.smart-splits-nvim {optional = true;})
    (entry vp.which-key-nvim {optional = true;})
    (entry vp.gitsigns-nvim {optional = true;})
    (entry vp.conform-nvim {optional = true;})
    (entry vp.diffview-nvim {optional = true;})
    (entry vp.render-markdown-nvim {optional = true;})
    (entry vp.todo-comments-nvim {optional = true;})
    (entry vp.nvim-highlight-colors {optional = true;})
    (entry vp.lazydev-nvim {optional = true;})
  ];

  # Loaded only by default (dev machines).
  dev = [
    (entry vp.rustaceanvim {})
    (entry vp.haskell-tools-nvim {})
    (entry vp.nvim-jdtls {})
    (entry vp.nvim-dap {})
    (entry vp.nvim-dap-ui {})
    (entry vp.blink-compat {})
    (entry vp.cmp-dap {})
    (entry vp.nvim-lint {})
    (entry vp.cornelis {skipNonNix = true;})

    (entry vp.lean-nvim {optional = true;})
    (entry vp.codesnap-nvim {
      optional = true;
      skipNonNix = true;
    })
    (entry vp.nvim-ts-autotag {optional = true;})
    (entry vp.package-info-nvim {optional = true;})
    (entry vp.typst-preview-nvim {optional = true;})
  ];
}
