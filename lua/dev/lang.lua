-- Rust (rustaceanvim)
vim.g.rustaceanvim = {
  server = {
    default_settings = {
      ["rust-analyzer"] = {
        files = {
          watcher = "client",
          exclude = {
            ".git",
            "target",
            "node_modules",
            ".direnv",
            ".venv",
            "venv",
            "dist",
            "build",
            ".flatpak-builder",
          },
        },
        cargo = {
          extraEnv = {
            CARGO_PROFILE_RUST_ANALYZER_INHERITS = "dev",
          },
          extraArgs = { "--profile", "rust-analyzer" },
        },
        checkOnSave = true,
        check = {
          command = "clippy",
          allTargets = false,
          extraArgs = { "--no-deps" },
          allFeatures = true,
        },
        inlayHints = {
          expressionAdjustmentHints = { enable = "always" },
          implicitDrops = { enable = "always" },
          implicitSizedBoundHints = { enable = true },
        },
      },
    },
  },
}

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("rust-extra", { clear = true }),
  pattern = "rust",
  callback = function(args)
    vim.keymap.set("n", "<leader>la", function()
      vim.cmd.RustLsp("codeAction")
    end, { silent = true, buffer = args.buf, desc = "Code action (rust-analyzer)" })
  end,
})

-- Haskell (haskell-tools)
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("haskell-extra", { clear = true }),
  pattern = "haskell",
  callback = function(args)
    local ht = require("haskell-tools")
    local opts = { noremap = true, silent = true, buffer = args.buf }
    vim.keymap.set("n", "<leader>ll", vim.lsp.codelens.run, vim.tbl_extend("force", opts, { desc = "Run code lens" }))
    vim.keymap.set("n", "<leader>le", ht.lsp.buf_eval_all, vim.tbl_extend("force", opts, { desc = "Evaluate all snippets" }))
  end,
})

-- Linters (nvim-lint)
local lint = require("lint")
lint.linters_by_ft = {
  swift = { "swiftlint" },
  python = { "ruff" },
  haskell = { "hlint" },
}

vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "InsertLeave" }, {
  group = vim.api.nvim_create_augroup("nvim-lint", { clear = true }),
  callback = function()
    require("lint").try_lint()
  end,
})

-- Lean 4 (lazy-loaded on lean filetype)
require("lz.n").load({
  {
    "lean.nvim",
    ft = "lean",
    after = function()
      require("lean").setup({
        mappings = true,
        infoview = {
          orientation = "vertical",
          width = 40,
        },
      })
    end,
  },
})
