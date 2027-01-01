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
  wk_group("<leader>fg", "GitHub", "󰊤", "purple"),
  wk_group("<leader>l", "LSP", "󰅩", "orange"),
  wk_group("<leader>h", "Git hunks", "󰘬", "orange"),
  wk_group("<leader>t", "Toggle", "󰔡", "yellow"),
  wk_group("<leader>u", "UI", "󰍹", "cyan"),
  wk_entry("<leader>c", "󰧧", "red"),
  wk_entry("<leader>C", "󰧧", "red"),
  wk_entry("<leader>/", "󰆂", "yellow", { mode = { "n", "x" } }),
  wk_entry("<leader>q", "󰖭", "red"),
  wk_entry("<leader>Q", "󰩈", "red"),
  wk_entry("<leader>w", "󰆓", "green"),
  wk_entry("<leader>g", "󰊢", "orange"),
  wk_entry("<leader>e", "󰙅", "blue"),
  wk_entry("<leader>;", "󰇘", "purple"),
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
  wk_group("<leader>d", "Debugger", "󰃤", "red"),
}

local react_filetypes = {
  "javascript",
  "javascriptreact",
  "typescript",
  "typescriptreact",
}

local specs = {
  {
    "blink.cmp",
    event = { "InsertEnter", "CmdlineEnter" },
    after = function()
      require("terminal.plugins.blink").setup()
    end,
  },

  {
    "nvim-dap",
    cmd = { "DapContinue", "DapToggleBreakpoint", "DapNew" },
    keys = require("terminal.dap").keys,
    before = function()
      pcall(vim.cmd.packadd, "nvim-nio")
      pcall(vim.cmd.packadd, "nvim-dap-ui")
      pcall(vim.cmd.packadd, "blink.compat")
      pcall(vim.cmd.packadd, "cmp-dap")
    end,
    after = function()
      require("terminal.dap").setup()
    end,
  },

  {
    "nvim-lint",
    ft = { "swift", "python", "haskell" },
    after = function()
      local lint = require("lint")
      lint.linters_by_ft = {
        swift = { "swiftlint" },
        python = { "ruff" },
        haskell = { "hlint" },
      }
      vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "InsertLeave" }, {
        group = vim.api.nvim_create_augroup("nvim-lint", { clear = true }),
        callback = function()
          lint.try_lint()
        end,
      })
      lint.try_lint()
    end,
  },

  {
    "nvim-jdtls",
    ft = "java",
    after = function()
      require("terminal.java").setup()
    end,
  },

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

  {
    "noice.nvim",
    event = "DeferredUIEnter",
    after = function()
      ---@diagnostic disable-next-line: param-type-mismatch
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
      ---@diagnostic disable-next-line: undefined-field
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
    before = function()
      pcall(vim.cmd.packadd, "smart-splits-backend-rex")
    end,
    keys = {
      {
        "<C-h>",
        function()
          require("smart-splits").move_cursor_left()
        end,
        mode = "n",
        desc = "Move focus to the left window",
      },
      {
        "<C-j>",
        function()
          require("smart-splits").move_cursor_down()
        end,
        mode = "n",
        desc = "Move focus to the lower window",
      },
      {
        "<C-k>",
        function()
          require("smart-splits").move_cursor_up()
        end,
        mode = "n",
        desc = "Move focus to the upper window",
      },
      {
        "<C-l>",
        function()
          require("smart-splits").move_cursor_right()
        end,
        mode = "n",
        desc = "Move focus to the right window",
      },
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
        ignored_filetypes = { "snacks_picker_list", "snacks_picker_input" },
        mux = {
          backend = "smart-splits-backend-rex",
          warn_if_unusable = false,
        },
      })
    end,
  },

  {
    "which-key.nvim",
    event = "DeferredUIEnter",
    after = function()
      ---@diagnostic disable-next-line: param-type-mismatch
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
          local buf_key = vim.fn.has("nvim-0.13") == 1 and "buf" or "buffer"
          local function map(mode, lhs, rhs, opts)
            opts = opts or {}
            opts[buf_key] = bufnr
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
          -- <leader>hs on a staged hunk unstages it; this unstages the whole buffer.
          map("n", "<leader>hu", gitsigns.reset_buffer_index, { desc = "Git unstage buffer" })
          map("n", "<leader>hR", gitsigns.reset_buffer, { desc = "Git reset buffer" })
          map("n", "<leader>hp", gitsigns.preview_hunk, { desc = "Git preview hunk" })
          map("n", "<leader>hi", gitsigns.preview_hunk_inline, { desc = "Git preview hunk inline" })
          map("n", "<leader>hb", gitsigns.blame_line, { desc = "Git blame line" })
          map("n", "<leader>hd", gitsigns.diffthis, { desc = "Git diff against index" })
          map("n", "<leader>hD", function()
            gitsigns.diffthis("@")
          end, { desc = "Git diff against last commit" })
          map("n", "<leader>tb", gitsigns.toggle_current_line_blame, { desc = "Toggle git blame line" })
        end,
      })
    end,
  },

  {
    "conform.nvim",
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
    "dropbar.nvim",
    event = "DeferredUIEnter",
    before = function()
      if vim.g.nix_managed then
        pcall(vim.cmd.packadd, "telescope-fzf-native.nvim")
      end
    end,
    keys = {
      {
        "<leader>;",
        function()
          require("dropbar.api").pick()
        end,
        desc = "Pick symbols in winbar",
      },
      {
        "[;",
        function()
          require("dropbar.api").goto_context_start()
        end,
        desc = "Go to start of current context",
      },
      {
        "];",
        function()
          require("dropbar.api").select_next_context()
        end,
        desc = "Select next context",
      },
    },
    after = function()
      require("dropbar").setup()
    end,
  },

  {
    "render-markdown.nvim",
    -- Load on DeferredUIEnter (not just ft=markdown) so snacks.picker's markdown
    -- previewer finds package.loaded["render-markdown"] before any .md is opened.
    event = "DeferredUIEnter",
    after = function()
      ---@diagnostic disable-next-line: undefined-field
      require("render-markdown").setup({
        -- snacks.image renders LaTeX math; disabling here avoids missing-tool warnings.
        latex = { enabled = false },
      })
    end,
  },

  {
    "todo-comments.nvim",
    event = "DeferredUIEnter",
    after = function()
      ---@diagnostic disable-next-line: undefined-field
      require("todo-comments").setup({})
    end,
  },

  {
    "nvim-highlight-colors",
    event = "DeferredUIEnter",
    after = function()
      ---@diagnostic disable-next-line: undefined-field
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
      ---@diagnostic disable-next-line: param-type-mismatch
      require("lazydev").setup({
        library = {
          -- By path: under Nix the plugin's directory isn't named snacks.nvim.
          {
            path = vim.fs.dirname(vim.fs.dirname(vim.api.nvim_get_runtime_file("lua/snacks/init.lua", false)[1])),
            words = { "Snacks" },
          },
        },
      })
    end,
  },

  {
    "nvim-ts-autotag",
    ft = vim.list_extend(vim.deepcopy(react_filetypes), { "html", "xml", "markdown" }),
    after = function()
      require("nvim-ts-autotag").setup()
    end,
  },

  {
    "package-info.nvim",
    event = "BufReadPre package.json",
    after = function()
      local pkg_info = require("package-info")
      pkg_info.setup({ autostart = false })

      local function has_js_deps(bufnr)
        local text = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), "\n")
        local ok, data = pcall(vim.json.decode, text)
        if not ok or type(data) ~= "table" then
          return false
        end
        return type(data.dependencies) == "table"
          or type(data.devDependencies) == "table"
          or type(data.peerDependencies) == "table"
          or type(data.optionalDependencies) == "table"
      end

      local function has_pkg_manager(bufnr)
        local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
        if dir and vim.fs.find("pnpm-lock.yaml", { path = dir, upward = true })[1] then
          return vim.fn.executable("pnpm") == 1
        end
        if dir and vim.fs.find("yarn.lock", { path = dir, upward = true })[1] then
          return vim.fn.executable("yarn") == 1
        end
        return vim.fn.executable("npm") == 1
      end

      vim.api.nvim_create_autocmd("BufEnter", {
        group = vim.api.nvim_create_augroup("package-info-guard", { clear = true }),
        pattern = "package.json",
        callback = function(args)
          if has_js_deps(args.buf) and has_pkg_manager(args.buf) then
            pkg_info.show()
          end
        end,
      })
    end,
  },
}

-- codesnap relies on a Rust native binary; only register when Nix-managed.
if vim.g.nix_managed then
  table.insert(specs, {
    "codesnap.nvim",
    cmd = {
      "CodeSnap",
      "CodeSnapSave",
      "CodeSnapASCII",
      "CodeSnapHighlight",
      "CodeSnapHighlightSave",
    },
    after = function()
      require("codesnap").setup({
        show_line_number = true,
        snapshot_config = {
          window = {
            mac_window_bar = true,
          },
          code_config = {
            breadcrumbs = {
              enable = false,
            },
          },
        },
      })
    end,
  })
end

return specs
