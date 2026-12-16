local biome_global_dir = vim.fs.joinpath(vim.g.my_config_dir, "extra")

local function biome_env(_, ctx)
  if vim.fs.root(ctx.dirname, { "biome.json", "biome.jsonc", ".biome.json", ".biome.jsonc" }) then
    return {}
  end
  return { BIOME_CONFIG_PATH = biome_global_dir }
end

local function wk_entry(lhs, icon, color, extra)
  return vim.tbl_extend("force", { lhs, icon = { icon = icon, color = color } }, extra or {})
end

local function wk_group(lhs, name, icon, color)
  return wk_entry(lhs, icon, color, { group = name })
end

local wk_spec = {
  wk_group("<leader>f", "Find", "󰍉", "green"),
  wk_group("<leader>l", "LSP", "󰅩", "orange"),
  wk_group("<leader>h", "Git hunks", "󰘬", "orange"),
  wk_group("<leader>t", "Toggle", "󰔡", "yellow"),
  wk_group("<leader>u", "UI", "󰍹", "cyan"),
  wk_entry("<leader>c", "󰧧", "red"),
  wk_entry("<leader>/", "󰆂", "yellow", { mode = { "n", "x" } }),
  wk_entry("<leader>q", "󰖭", "red"),
  wk_entry("<leader>Q", "󰩈", "red"),
  wk_entry("<leader>w", "󰆓", "green"),
  wk_entry("<leader>g", "󰊢", "orange"),
  wk_entry("<leader>e", "󰙅", "blue"),
  wk_entry("<leader>ui", "󰉶", "cyan"),
  wk_entry("gd", "󰓾", "green"),
  wk_entry("gD", "󰩷", "green"),
  wk_entry("gr", "󰌹", "cyan"),
  wk_entry("gi", "󰣖", "orange"),
  wk_entry("gh", "󱘎", "purple"),
  wk_entry("]m", "󰊕", "purple", { mode = { "n", "x", "o" } }),
  wk_entry("[m", "󰊕", "purple", { mode = { "n", "x", "o" } }),
  wk_entry("]]", "󰆧", "cyan", { mode = { "n", "x", "o" } }),
  wk_entry("[[", "󰆧", "cyan", { mode = { "n", "x", "o" } }),
  wk_entry("af", "󰊕", "purple", { mode = { "x", "o" } }),
  wk_entry("if", "󰊕", "purple", { mode = { "x", "o" } }),
  wk_entry("ac", "󰆧", "cyan", { mode = { "x", "o" } }),
  wk_entry("ic", "󰆧", "cyan", { mode = { "x", "o" } }),
}

if vim.g.my_profile == "dev" then
  table.insert(wk_spec, wk_group("<leader>d", "Debugger", "󰃤", "red"))
end

return {
  {
    "noice.nvim",
    event = "DeferredUIEnter",
    after = function()
      require("noice").setup({
        lsp = {
          signature = { enabled = false },
          hover = { enabled = false },
        },
        cmdline = {
          enabled = true,
          view = "cmdline_popup",
        },
        notify = { enabled = false },
        presets = {
          bottom_search = true,
          command_palette = true,
          long_message_to_split = true,
          inc_rename = false,
          lsp_doc_border = false,
        },
      })
    end,
  },

  {
    "flash.nvim",
    event = "DeferredUIEnter",
    after = function()
      require("flash").setup({})
    end,
  },

  {
    "nvim-treesitter-textobjects",
    event = "DeferredUIEnter",
    after = function()
      require("nvim-treesitter-textobjects").setup({
        select = {
          lookahead = true,
          include_surrounding_whitespace = false,
        },
        move = {
          set_jumps = true,
        },
      })
    end,
  },

  {
    "smart-splits.nvim",
    event = "DeferredUIEnter",
    keys = {
      {
        "<C-Up>",
        function()
          require("smart-splits").resize_up()
        end,
        mode = { "n", "t" },
        desc = "Resize split up",
      },
      {
        "<C-Down>",
        function()
          require("smart-splits").resize_down()
        end,
        mode = { "n", "t" },
        desc = "Resize split down",
      },
      {
        "<C-Left>",
        function()
          require("smart-splits").resize_left()
        end,
        mode = { "n", "t" },
        desc = "Resize split left",
      },
      {
        "<C-Right>",
        function()
          require("smart-splits").resize_right()
        end,
        mode = { "n", "t" },
        desc = "Resize split right",
      },
    },
    after = function()
      require("smart-splits").setup({
        ignored_filetypes = { "SnacksExplorer" },
      })
    end,
  },

  {
    "which-key.nvim",
    event = "DeferredUIEnter",
    after = function()
      require("which-key").setup({
        spec = wk_spec,
      })
    end,
  },

  {
    "gitsigns.nvim",
    event = "DeferredUIEnter",
    after = function()
      require("gitsigns").setup({
        signs = {
          add = { text = "┃" },
          change = { text = "┃" },
          delete = { text = "_" },
          topdelete = { text = "‾" },
          changedelete = { text = "~" },
          untracked = { text = "┆" },
        },
        current_line_blame = true,
        on_attach = function(bufnr)
          local gitsigns = require("gitsigns")
          local function map(mode, lhs, rhs, opts)
            opts = opts or {}
            opts.buffer = bufnr
            vim.keymap.set(mode, lhs, rhs, opts)
          end

          map("n", "]c", function()
            if vim.wo.diff then
              vim.cmd.normal({ "]c", bang = true })
            else
              gitsigns.nav_hunk("next")
            end
          end, { desc = "Jump to next git change" })

          map("n", "[c", function()
            if vim.wo.diff then
              vim.cmd.normal({ "[c", bang = true })
            else
              gitsigns.nav_hunk("prev")
            end
          end, { desc = "Jump to previous git change" })

          map("v", "<leader>hs", function()
            gitsigns.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
          end, { desc = "Stage git hunk" })

          map("v", "<leader>hr", function()
            gitsigns.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
          end, { desc = "Reset git hunk" })

          map("n", "<leader>hs", gitsigns.stage_hunk, { desc = "Git stage hunk" })
          map("n", "<leader>hr", gitsigns.reset_hunk, { desc = "Git reset hunk" })
          map("n", "<leader>hS", gitsigns.stage_buffer, { desc = "Git stage buffer" })
          map("n", "<leader>hu", gitsigns.undo_stage_hunk, { desc = "Git undo stage hunk" })
          map("n", "<leader>hR", gitsigns.reset_buffer, { desc = "Git reset buffer" })
          map("n", "<leader>hp", gitsigns.preview_hunk, { desc = "Git preview hunk" })
          map("n", "<leader>hb", gitsigns.blame_line, { desc = "Git blame line" })
          map("n", "<leader>hd", gitsigns.diffthis, { desc = "Git diff against index" })
          map("n", "<leader>hD", function()
            gitsigns.diffthis("@")
          end, { desc = "Git diff against last commit" })
          map("n", "<leader>tb", gitsigns.toggle_current_line_blame, { desc = "Toggle git blame line" })
          map("n", "<leader>tD", gitsigns.toggle_deleted, { desc = "Toggle git deleted" })
        end,
      })
    end,
  },

  {
    "conform.nvim",
    event = "BufWritePre",
    cmd = { "ConformInfo" },
    keys = {
      {
        "<leader>lf",
        function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        mode = "n",
        desc = "Format buffer",
      },
    },
    after = function()
      require("conform").setup({
        notify_on_error = true,
        format_on_save = nil,
        formatters_by_ft = {
          swift = { "swiftformat" },
          typst = { "typstyle" },
          json = { "biome" },
          html = { "biome-html" },
          css = { "biome" },
          markdown = { "biome" },
          javascript = { "biome-check" },
          javascriptreact = { "biome-check" },
          typescript = { "biome-check" },
          typescriptreact = { "biome-check" },
          haskell = { "ormolu" },
          ocaml = { "ocamlformat" },
          python = { "ruff_fix", "ruff_organize_imports", "ruff_format" },
          nix = { "alejandra" },
          elm = { "elm_format" },
        },
        formatters = {
          biome = { env = biome_env },
          ["biome-html"] = {
            inherit = "biome",
            append_args = { "--html-formatter-enabled=true" },
            env = biome_env,
          },
        },
      })
    end,
  },

  {
    "diffview.nvim",
    cmd = {
      "DiffviewOpen",
      "DiffviewClose",
      "DiffviewToggleFiles",
      "DiffviewFocusFiles",
      "DiffviewRefresh",
      "DiffviewFileHistory",
    },
    after = function()
      require("diffview").setup({})
    end,
  },

  {
    "render-markdown.nvim",
    -- Load on DeferredUIEnter (not just ft=markdown) so snacks.picker's markdown
    -- previewer finds package.loaded["render-markdown"] before any .md is opened.
    event = "DeferredUIEnter",
    after = function()
      require("render-markdown").setup({})
    end,
  },

  {
    "todo-comments.nvim",
    event = "DeferredUIEnter",
    after = function()
      require("todo-comments").setup({})
    end,
  },

  {
    "nvim-highlight-colors",
    event = "DeferredUIEnter",
    after = function()
      require("nvim-highlight-colors").setup({
        render = "virtual",
        virtual_symbol = "■",
        virtual_symbol_prefix = " ",
        virtual_symbol_suffix = "",
        virtual_symbol_position = "eow",
        -- Tailwind classes are handled via LSP documentColor in lua/terminal/lsp.lua.
        enable_tailwind = false,
      })
    end,
  },

  {
    "lazydev.nvim",
    ft = "lua",
    after = function()
      require("lazydev").setup({
        library = {
          { path = "${3rd}/luv/library", words = { "vim%.uv" } },
          { path = "snacks.nvim", words = { "Snacks" } },
        },
      })
    end,
  },
}
