-- Rust (rustaceanvim) & Haskell (haskell-tools) lightweight globals and FileType hooks.
local is_darwin = (vim.uv.os_uname() or {}).sysname == "Darwin"
local codelldb_cmd = vim.env.NVIM_CODELLDB_PATH or (vim.fn.executable("codelldb") == 1 and "codelldb" or nil)

local rust_dap
if is_darwin then
  rust_dap = {
    adapter = {
      type = "executable",
      name = "lldb",
      command = "/usr/bin/xcrun",
      args = { "lldb-dap" },
    },
    configuration = {
      name = "Rust debug client",
      type = "lldb",
      request = "launch",
      stopOnEntry = false,
      -- Avoid integratedTerminal timeout on macOS lldb-dap.
      console = "internalConsole",
    },
  }
elseif codelldb_cmd then
  rust_dap = {
    adapter = {
      type = "server",
      port = "${port}",
      executable = {
        command = codelldb_cmd,
        args = { "--port", "${port}" },
      },
    },
  }
end

vim.g.rustaceanvim = {
  dap = rust_dap,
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
  group = vim.api.nvim_create_augroup("haskell-extra", { clear = true }),
  pattern = "haskell",
  callback = function(args)
    local ht = require("haskell-tools")
    local buf_key = vim.fn.has("nvim-0.13") == 1 and "buf" or "buffer"
    local opts = { silent = true, [buf_key] = args.buf }
    vim.keymap.set("n", "<leader>ll", vim.lsp.codelens.run, vim.tbl_extend("force", opts, { desc = "Run code lens" }))
    vim.keymap.set(
      "n",
      "<leader>le",
      ht.lsp.buf_eval_all,
      vim.tbl_extend("force", opts, { desc = "Evaluate all snippets" })
    )
  end,
})
