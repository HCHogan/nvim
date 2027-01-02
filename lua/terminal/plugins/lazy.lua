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
  wk_group("<leader>D", "DiffBandit", "󰦓", "blue"),
}

local function diffbandit_neighbor(dir)
  local db = package.loaded["diffbandit"]
  if not (db and db.is_running({ panel = true })) then
    return nil
  end
  local cur = vim.api.nvim_get_current_win()
  if vim.api.nvim_win_get_config(cur).relative ~= "" then
    return nil
  end

  local function rect(win)
    local pos = vim.api.nvim_win_get_position(win)
    return {
      top = pos[1],
      left = pos[2],
      bottom = pos[1] + vim.api.nvim_win_get_height(win),
      right = pos[2] + vim.api.nvim_win_get_width(win),
    }
  end

  local function span_dist(point, lo, hi)
    if point < lo then
      return lo - point
    elseif point >= hi then
      return point - hi + 1
    end
    return 0
  end

  local function is_navigable(win)
    local cfg = vim.api.nvim_win_get_config(win)
    if cfg.relative ~= "" or cfg.focusable == false then
      return false
    end
    local buf = vim.api.nvim_win_get_buf(win)
    if
      vim.api.nvim_win_get_height(win) == 1
      and vim.bo[buf].buftype == "nofile"
      and not vim.bo[buf].modifiable
      and vim.api.nvim_buf_get_name(buf) == ""
    then
      return false
    end
    return true
  end

  local a = rect(cur)
  local anchor_row = a.top + vim.fn.winline() - 1
  local anchor_col = a.left + vim.fn.wincol() - 1
  local best_win, best_primary, best_secondary

  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if win ~= cur and is_navigable(win) then
      local b = rect(win)
      local primary, secondary
      if dir == "left" and b.right <= a.left and math.min(a.bottom, b.bottom) > math.max(a.top, b.top) then
        primary = a.left - b.right
        secondary = span_dist(anchor_row, b.top, b.bottom)
      elseif dir == "right" and b.left >= a.right and math.min(a.bottom, b.bottom) > math.max(a.top, b.top) then
        primary = b.left - a.right
        secondary = span_dist(anchor_row, b.top, b.bottom)
      elseif dir == "up" and b.bottom <= a.top and math.min(a.right, b.right) > math.max(a.left, b.left) then
        primary = a.top - b.bottom
        secondary = span_dist(anchor_col, b.left, b.right)
      elseif dir == "down" and b.top >= a.bottom and math.min(a.right, b.right) > math.max(a.left, b.left) then
        primary = b.top - a.bottom
        secondary = span_dist(anchor_col, b.left, b.right)
      end
      if
        primary
        and (not best_primary or primary < best_primary or (primary == best_primary and secondary < best_secondary))
      then
        best_win, best_primary, best_secondary = win, primary, secondary
      end
    end
  end
  return best_win
end

local function smart_move(dir)
  local target = diffbandit_neighbor(dir)
  if target then
    vim.api.nvim_set_current_win(target)
    return
  end
  require("smart-splits")["move_cursor_" .. dir]()
end

local function blend_hex(bg, fg, alpha)
  local function rgb(hex)
    return tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16)
  end
  local br, bg_c, bb = rgb(bg)
  local fr, fg_c, fb = rgb(fg)
  local function mix(a, b)
    return math.floor(a + (b - a) * alpha + 0.5)
  end
  return string.format("#%02x%02x%02x", mix(br, fr), mix(bg_c, fg_c), mix(bb, fb))
end

local function diffbandit_theme()
  local ok, eg_colors = pcall(require, "evergarden.colors")
  if not ok then
    return { auto_refresh = true }
  end
  local c = eg_colors.get()
  local light = vim.o.background == "light"
  local panel_current_bg = light and c.surface1 or c.surface0
  return {
    auto_refresh = false,
    colors = {
      add = blend_hex(c.base, c.green, light and 0.25 or 0.18),
      delete = blend_hex(c.base, c.red, light and 0.24 or 0.19),
      change = blend_hex(c.base, c.blue, light and 0.28 or 0.18),
      change_emphasis = blend_hex(c.base, c.blue, light and 0.42 or 0.32),
    },
    highlights = {
      DiffBanditStatus = { bg = c.mantle, fg = c.text },
      DiffBanditStatusLine = { bg = c.mantle, fg = c.subtext0 },
      DiffBanditStatusAccent = { bg = c.mantle, fg = c.green, bold = true },
      DiffBanditStatusMuted = { bg = c.mantle, fg = c.overlay2 },
      DiffBanditAccentText = { fg = c.green, bold = true },
      DiffBanditMutedText = { fg = c.overlay2 },
      DiffBanditSplit = { fg = c.surface1, bg = c.base },
      DiffBanditPanelCurrent = { bg = panel_current_bg },
      DiffBanditPanelCurrentMarker = { fg = c.green, bg = panel_current_bg, bold = true },
      DiffBanditFold = { bg = c.mantle, fg = c.overlay2, italic = true },
      DiffBanditFoldLineNumber = { bg = c.mantle, fg = c.overlay1 },
      DiffBanditOverviewCursor = { fg = c.green, underline = true, sp = c.green, bold = true },
      DiffBanditLogHash = { fg = c.pink },
      DiffBanditLogRef = { fg = c.aqua },
      DiffBanditLogHead = { fg = c.green, bold = true },
      DiffBanditLogTag = { fg = c.yellow },
    },
  }
end

local function diffbandit_opts()
  return {
    git = {
      panel = {
        width = 30,
        view = "tree",
      },
    },
    merge = {
      auto_apply_non_conflicting = true,
    },
    ui = {
      theme = diffbandit_theme(),
    },
  }
end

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
          smart_move("left")
        end,
        mode = "n",
        desc = "Move focus to the left window",
      },
      {
        "<C-j>",
        function()
          smart_move("down")
        end,
        mode = "n",
        desc = "Move focus to the lower window",
      },
      {
        "<C-k>",
        function()
          smart_move("up")
        end,
        mode = "n",
        desc = "Move focus to the upper window",
      },
      {
        "<C-l>",
        function()
          smart_move("right")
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
          map("n", "<leader>hd", function()
            require("lz.n").trigger_load("diffbandit.nvim")
            require("diffbandit").git_file(nil, { mode = "unstaged" })
          end, { desc = "Git diff against index" })
          map("n", "<leader>hD", function()
            require("lz.n").trigger_load("diffbandit.nvim")
            require("diffbandit").git_file(nil, { mode = "all" })
          end, { desc = "Git diff against HEAD" })
          map("n", "<leader>tb", gitsigns.toggle_current_line_blame, { desc = "Toggle git blame line" })
        end,
      })
    end,
  },

  {
    "diffbandit.nvim",
    cmd = { "DiffBandit", "DiffBanditLaunch" },
    keys = {
      { "<leader>D<space>", "<Cmd>DiffBandit menu<CR>", desc = "DiffBandit menu" },
      { "<leader>Dg", "<Cmd>DiffBandit git<CR>", desc = "Git diff (all changes)" },
      { "<leader>Df", "<Cmd>DiffBandit current<CR>", desc = "Git diff (current file)" },
      { "<leader>Dc", "<Cmd>DiffBandit commit<CR>", desc = "Git commit panel" },
      { "<leader>Dl", "<Cmd>DiffBandit log<CR>", desc = "Git log" },
      { "<leader>Db", "<Cmd>DiffBandit branches<CR>", desc = "Git branches" },
      { "<leader>Ds", "<Cmd>DiffBandit stashes<CR>", desc = "Git stashes" },
      { "<leader>Dr", "<Cmd>DiffBandit reflog<CR>", desc = "Git reflog / jj ops" },
      { "<leader>Dm", "<Cmd>DiffBandit merge<CR>", desc = "Merge conflicts" },
      { "<leader>Dp", "<Cmd>DiffBandit pr<CR>", desc = "GitHub PR review" },
      { "<leader>Do", "<Cmd>DiffBandit orig<CR>", desc = "Diff buffer vs disk" },
    },
    after = function()
      local diffbandit = require("diffbandit")
      diffbandit.setup(diffbandit_opts())
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("diffbandit-evergarden-theme", { clear = true }),
        callback = function()
          diffbandit.setup(diffbandit_opts())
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
      local default_enable = require("dropbar.configs").opts.bar.enable
      require("dropbar").setup({
        bar = {
          enable = function(buf, win, info)
            local db = package.loaded["diffbandit"]
            if
              db
              and vim.api.nvim_win_is_valid(win)
              and db.is_running({ tab = vim.api.nvim_win_get_tabpage(win), panel = true })
            then
              return false
            end
            if type(default_enable) == "function" then
              return default_enable(buf, win, info)
            end
            return default_enable == true
          end,
        },
      })

      -- DiffBandit registers sessions after opening windows, so strip any dropbar
      -- winbar attached during Session.start once the session opens or switches files.
      vim.api.nvim_create_autocmd("User", {
        group = vim.api.nvim_create_augroup("dropbar-skip-diffbandit", { clear = true }),
        pattern = { "DiffBanditSessionOpen", "DiffBanditFileChanged" },
        callback = function(ev)
          local tab = (type(ev.data) == "table" and ev.data.tabpage) or vim.api.nvim_get_current_tabpage()
          if not vim.api.nvim_tabpage_is_valid(tab) then
            return
          end
          local bar_utils = require("dropbar.utils.bar")
          for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
            if vim.api.nvim_win_is_valid(win) and vim.wo[win].winbar:find("dropbar", 1, true) then
              pcall(bar_utils.exec, "del", { win = win })
              vim.wo[win].winbar = ""
            end
          end
        end,
      })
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
