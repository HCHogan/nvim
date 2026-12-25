-- External LSP configuration: zero language servers are bundled in Neovim.
-- Base server definitions (cmd, filetypes, root_markers/root_dir) come from
-- nvim-lspconfig; this file only declares overrides and enables servers whose
-- executable is found on PATH (devshell > home profile > system).
local passwd = vim.uv.os_get_passwd()
local local_user = vim.env.USER or (passwd and passwd.username) or "postgres"

-- Custom end-of-word inline swatch for tailwind LSP document_color so it aligns
-- with nvim-highlight-colors's `virtual_symbol_position = "eow"`.
local color_ns = vim.api.nvim_create_namespace("hank_lsp_document_color")
local color_applied = {}

local function lsp_color_swatch(bufnr, range, hex_code)
  local tick = vim.api.nvim_buf_get_changedtick(bufnr)
  if color_applied[bufnr] ~= tick then
    vim.api.nvim_buf_clear_namespace(bufnr, color_ns, 0, -1)
    color_applied[bufnr] = tick
  end

  local group = "HankLspColor" .. hex_code:gsub("#", "")
  vim.api.nvim_set_hl(0, group, { fg = hex_code, default = true })
  vim.api.nvim_buf_set_extmark(bufnr, color_ns, range.end_row, range.end_col, {
    virt_text = { { " ■", group } },
    virt_text_pos = "inline",
  })
end

-- Shared capabilities for every server (includes blink.cmp completion fields
-- statically so blink.cmp can stay lazy-loaded until InsertEnter/CmdlineEnter).
vim.lsp.config("*", {
  capabilities = {
    textDocument = {
      completion = {
        dynamicRegistration = false,
        insertTextMode = 1,
        completionItem = {
          snippetSupport = true,
          commitCharactersSupport = false,
          preselectSupport = false,
          insertReplaceSupport = true,
          insertTextModeSupport = { valueSet = { 1 } },
          resolveSupport = {
            properties = { "documentation", "detail", "additionalTextEdits", "command", "data" },
          },
        },
      },
    },
  },
})

-- Each entry:
--   exe    explicit binary name for the PATH guard (only needed when upstream
--          nvim-lspconfig defines cmd as a function)
--   config overrides merged on top of nvim-lspconfig's lsp/<name>.lua
local external_servers = {
  bashls = {},

  clangd = {
    config = {
      cmd = { "clangd", "--background-index" },
    },
  },

  cssls = {
    exe = "vscode-css-language-server",
  },

  elmls = {},

  -- Its libraries and LuaJIT runtime come from lazydev.nvim.
  emmylua_ls = {
    config = {
      settings = {
        emmylua = {
          diagnostics = {
            -- Most Neovim plugin setup() annotations follow LuaLS partial-table conventions.
            disable = { "missing-fields" },
          },
          workspace = {
            -- Its specs stub _G.vim, which hides the real vim.fn.
            ignoreGlobs = { "**/*nvim-highlight-colors*/**/*_spec.lua" },
          },
        },
      },
    },
  },

  html = {
    exe = "vscode-html-language-server",
  },

  jsonls = {
    exe = "vscode-json-language-server",
  },

  neocmake = {},

  nil_ls = {
    config = {
      settings = {
        ["nil"] = {
          nix = {
            flake = { autoArchive = true },
          },
        },
      },
    },
  },

  postgres_lsp = {
    config = {
      workspace_required = false,
      settings = {
        db = {
          host = "127.0.0.1",
          database = local_user,
          username = local_user,
        },
      },
    },
  },

  tailwindcss = {
    exe = "tailwindcss-language-server",
    config = {
      -- Upstream's list without its .git fallback, which starts the server in
      -- every repo. Drop this once nvim-lspconfig is past v2.14.0 (#4618).
      root_dir = function(bufnr, on_dir)
        local util = require("lspconfig.util")
        local fname = vim.api.nvim_buf_get_name(bufnr)
        local markers = {}
        for _, name in ipairs({ "tailwind", "postcss" }) do
          for _, ext in ipairs({ "js", "cjs", "mjs", "ts" }) do
            table.insert(markers, name .. ".config." .. ext)
          end
        end
        markers = util.insert_package_json(markers, "tailwindcss", fname)
        markers = util.root_markers_with_field(markers, { "mix.lock", "Gemfile.lock" }, "tailwind", fname)
        on_dir(vim.fs.dirname(vim.fs.find(markers, { path = fname, upward = true })[1]))
      end,
      settings = {
        tailwindCSS = {
          classFunctions = { "cn", "clsx", "cva", "tw", "twMerge" },
        },
      },
    },
  },

  tinymist = {},

  tombi = {},

  ty = {},

  vtsls = {
    config = {
      settings = {
        vtsls = {
          experimental = {
            completion = { enableServerSideFuzzyMatch = true },
          },
        },
        typescript = {
          updateImportsOnFileMove = { enabled = "always" },
          suggest = { completeFunctionCalls = true },
          inlayHints = {
            parameterNames = { enabled = "literals" },
            parameterTypes = { enabled = true },
            propertyDeclarationTypes = { enabled = true },
            functionLikeReturnTypes = { enabled = true },
            variableTypes = { enabled = false },
          },
        },
      },
    },
  },

  yamlls = {
    exe = "yaml-language-server",
    config = {
      settings = {
        redhat = {
          telemetry = { enabled = false },
        },
      },
    },
  },
}

for name, srv in pairs(external_servers) do
  if srv.config then
    vim.lsp.config(name, srv.config)
  end
  local executable = srv.exe
  if not executable then
    local lsp_config = vim.lsp.config[name]
    local cmd = type(lsp_config) == "table" and lsp_config.cmd or nil
    executable = type(cmd) == "table" and cmd[1] or nil
  end
  if type(executable) == "string" and vim.fn.executable(executable) == 1 then
    vim.lsp.enable(name)
  end
end

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("lsp-keymaps-and-color", { clear = true }),
  callback = function(args)
    local buf = args.buf
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    local buf_key = vim.fn.has("nvim-0.13") == 1 and "buf" or "buffer"
    local function map(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { [buf_key] = buf, silent = true, desc = desc })
    end

    map("n", "gd", vim.lsp.buf.definition, "Go to definition")
    map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
    map("n", "gr", vim.lsp.buf.references, "References")
    map("n", "gi", vim.lsp.buf.implementation, "Go to implementation")
    map("n", "<leader>lr", vim.lsp.buf.rename, "Rename symbol")
    if client and client.name == "rust-analyzer" then
      map("n", "<leader>la", function()
        vim.cmd.RustLsp("codeAction")
      end, "Code action (rust-analyzer)")
    else
      map("n", "<leader>la", vim.lsp.buf.code_action, "Code action")
    end
    map("n", "<leader>ld", function()
      vim.diagnostic.open_float()
    end, "Hover diagnostic")
    -- Normal mode only so 'g' never intercepts snippet placeholders.
    map("n", "gh", function()
      vim.lsp.buf.typehierarchy("supertypes")
    end, "Type hierarchy")
    map("", "<leader>lH", function()
      local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = buf })
      vim.lsp.inlay_hint.enable(not enabled, { bufnr = buf })
    end, "Toggle inlay hints")

    -- Only tailwind uses LSP documentColor; cssls would double-render with highlight-colors.
    if client and client.name == "tailwindcss" then
      vim.lsp.document_color.enable(true, { bufnr = buf, client_id = client.id }, { style = lsp_color_swatch })
    end

    -- Built-in live preview via tinymist LSP (no separate preview plugin or websocat needed).
    if client and client.name == "tinymist" then
      local function start_preview()
        client:exec_cmd({
          title = "Start Typst Preview",
          command = "tinymist.startDefaultPreview",
          arguments = {},
        }, { bufnr = buf })
      end
      map("n", "<leader>tp", start_preview, "Start Typst preview")
      vim.api.nvim_buf_create_user_command(buf, "TypstPreview", start_preview, {
        desc = "Start tinymist live Typst preview",
      })
    end
  end,
})
