local M = {}

function M.setup()
  local dap_filetypes = { "dap-repl", "dapui_watches", "dapui_hover" }
  local mini_icons = require("mini.icons")
  local color_kind = require("blink.cmp.types").CompletionItemKind.Color

  local function resolve_kind_icon(ctx)
    local icon, hl = ctx.kind_icon, ctx.kind_hl
    local src = ctx.source_name

    if src == "Path" then
      local p_icon, p_hl = mini_icons.get(ctx.kind == "Folder" and "directory" or "file", ctx.label or "")
      if p_icon then
        icon, hl = p_icon, p_hl
      end
    elseif src == "Snippets" then
      local s_icon, s_hl = mini_icons.get("lsp", "snippet")
      if s_icon then
        icon, hl = s_icon, s_hl
      end
    else
      local is_hex_color = hl and hl:match("^HexColor") ~= nil
      local l_icon, l_hl = mini_icons.get("lsp", ctx.kind or "")
      if l_icon then
        icon = l_icon
        if not is_hex_color and l_hl then
          hl = l_hl
        end
      end
      if src == "LSP" and ctx.item and ctx.item.kind == color_kind then
        local ok, hl_colors = pcall(require, "nvim-highlight-colors")
        if ok and hl_colors then
          local color_item = hl_colors.format(ctx.item.documentation, { kind = ctx.kind })
          if color_item then
            if color_item.abbr and color_item.abbr ~= "" then
              icon = color_item.abbr
            end
            if color_item.abbr_hl_group then
              hl = color_item.abbr_hl_group
            end
          end
        end
      end
    end

    return icon, hl
  end

  local sources = {
    default = { "lsp", "path", "snippets", "buffer" },
    per_filetype = {
      lua = { "lazydev", "lsp", "path", "snippets", "buffer" },
    },
    providers = {
      lazydev = {
        name = "LazyDev",
        module = "lazydev.integrations.blink",
        score_offset = 100,
      },
      dap = {
        name = "dap",
        module = "blink.compat.source",
        score_offset = 100,
      },
      snippets = {
        opts = {
          search_paths = { vim.fs.joinpath(vim.g.my_config_dir, "snippets") },
        },
      },
    },
  }
  for _, ft in ipairs(dap_filetypes) do
    sources.per_filetype[ft] = { "dap" }
  end

  ---@diagnostic disable-next-line: param-type-mismatch
  require("blink.cmp").setup({
    enabled = function()
      if vim.bo.buftype == "prompt" then
        return vim.tbl_contains(dap_filetypes, vim.bo.filetype)
      end
      return vim.b.completion ~= false
    end,

    keymap = {
      ["<C-Space>"] = { "show", "show_documentation", "hide_documentation" },
      ["<Up>"] = { "select_prev", "fallback" },
      ["<Down>"] = { "select_next", "fallback" },
      ["<C-N>"] = { "select_next", "show" },
      ["<C-P>"] = { "select_prev", "show" },
      ["<C-J>"] = { "select_next", "fallback" },
      ["<C-K>"] = { "select_prev", "fallback" },
      ["<C-U>"] = { "scroll_documentation_up", "fallback" },
      ["<C-D>"] = { "scroll_documentation_down", "fallback" },
      ["<C-e>"] = { "hide", "fallback" },
      ["<CR>"] = { "accept", "fallback" },
      ["<Tab>"] = {
        "select_next",
        function(cmp)
          local line, col = unpack(vim.api.nvim_win_get_cursor(0))
          local cur_line = vim.api.nvim_buf_get_lines(0, line - 1, line, true)[1] or ""
          local has_words_before = col ~= 0 and cur_line:sub(col, col):match("%s") == nil
          if has_words_before or vim.api.nvim_get_mode().mode == "c" then
            return cmp.show()
          end
        end,
        "fallback",
      },
      ["<S-Tab>"] = {
        "select_prev",
        function(cmp)
          if vim.api.nvim_get_mode().mode == "c" then
            return cmp.show()
          end
        end,
        "fallback",
      },
      -- Avoid <M-h>/<M-l> (AeroSpace) and <M-i> (Ghostty quick terminal).
      ["<M-n>"] = { "snippet_forward", "fallback" },
      ["<M-b>"] = { "snippet_backward", "fallback" },
    },

    completion = {
      list = {
        selection = {
          preselect = false,
          auto_insert = true,
        },
      },
      menu = {
        auto_show = true,
        border = "rounded",
        winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder,CursorLine:PmenuSel,Search:None",
        draw = {
          treesitter = { "lsp" },
          components = {
            kind_icon = {
              text = function(ctx)
                local icon = resolve_kind_icon(ctx)
                return icon .. ctx.icon_gap
              end,
              highlight = function(ctx)
                local _, group = resolve_kind_icon(ctx)
                return { { group = group, priority = 20000 } }
              end,
            },
          },
        },
      },
      accept = {
        auto_brackets = { enabled = true },
      },
      documentation = {
        auto_show = true,
        auto_show_delay_ms = 0,
        window = {
          border = "rounded",
          winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder,CursorLine:PmenuSel,Search:None",
        },
      },
    },

    signature = {
      enabled = true,
      window = {
        border = "rounded",
        winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder",
      },
    },

    appearance = {
      nerd_font_variant = "mono",
    },

    sources = sources,

    -- Nix bundles the compiled Rust matcher; on non-Nix machines fall back quietly if unavailable.
    fuzzy = {
      implementation = vim.g.nix_managed and "prefer_rust_with_warning" or "prefer_rust",
    },
  })
end

return M
