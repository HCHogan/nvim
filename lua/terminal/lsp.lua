-- External LSP configuration: zero language servers are bundled in Neovim.
-- Every server is configured via native vim.lsp.config and enabled on VimEnter
-- only when its executable is found on PATH (devshell > home profile > system).
local react_filetypes = {
  "javascript",
  "javascriptreact",
  "typescript",
  "typescriptreact",
}

local local_user = vim.env.USER or (vim.uv.os_get_passwd().username or "postgres")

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
--   exe    optional executable name for the PATH guard (required when upstream
--          nvim-lspconfig defines cmd as a function)
--   config table passed to vim.lsp.config(name, config)
local external_servers = {
  bashls = {
    config = {
      cmd = { "bash-language-server", "start" },
      filetypes = { "bash", "sh" },
      root_markers = { ".git" },
      single_file_support = true,
      settings = {
        bashIde = {
          globPattern = vim.env.GLOB_PATTERN or "*@(.sh|.inc|.bash|.command)",
        },
      },
    },
  },

  clangd = {
    config = {
      cmd = { "clangd", "--background-index" },
      filetypes = { "c", "cpp" },
      root_markers = { ".clangd", "compile_commands.json" },
      single_file_support = true,
    },
  },

  cssls = {
    config = {
      filetypes = { "css", "scss", "less" },
      root_markers = { "package.json", ".git" },
      init_options = { provideFormatter = true },
      settings = {
        css = { validate = true },
        scss = { validate = true },
        less = { validate = true },
      },
    },
  },

  elmls = {
    config = {
      filetypes = { "elm" },
      root_markers = { "elm.json" },
      init_options = {
        elmReviewDiagnostics = "off",
        skipInstallPackageConfirmation = false,
        disableElmLSDiagnostics = false,
        onlyUpdateDiagnosticsOnSave = false,
      },
    },
  },

  html = {
    config = {
      filetypes = { "html" },
      root_markers = { "package.json", ".git" },
      init_options = {
        provideFormatter = true,
        embeddedLanguages = {
          css = true,
          javascript = true,
        },
        configurationSection = { "html", "css", "javascript" },
      },
    },
  },

  jsonls = {
    config = {
      filetypes = { "json", "jsonc" },
      root_markers = { ".git" },
      init_options = { provideFormatter = true },
    },
  },

  lua_ls = {
    config = {
      cmd = { "lua-language-server" },
      filetypes = { "lua" },
      root_markers = { ".luarc.json", ".luarc.jsonc", ".git" },
      settings = {
        Lua = {
          runtime = { version = "LuaJIT" },
          workspace = { checkThirdParty = false },
        },
      },
    },
  },

  neocmake = {
    config = {
      cmd = { "neocmakelsp", "--stdio" },
      filetypes = { "cmake" },
      root_markers = { ".git", "build", "cmake" },
      single_file_support = true,
    },
  },

  nil_ls = {
    config = {
      cmd = { "nil" },
      filetypes = { "nix" },
      root_markers = { ".git", "flake.nix", "flake.lock" },
      single_file_support = true,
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
      cmd = { "postgres-language-server", "lsp-proxy" },
      filetypes = { "sql" },
      root_markers = { "postgres-language-server.jsonc", ".git" },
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

  -- Keep upstream cmd function (prefers project node_modules/.bin) and root_dir.
  tailwindcss = {
    exe = "tailwindcss-language-server",
    config = {
      settings = {
        tailwindCSS = {
          classFunctions = { "cn", "clsx", "cva", "tw", "twMerge" },
        },
      },
    },
  },

  taplo = {
    config = {
      cmd = { "taplo", "lsp", "stdio" },
      filetypes = { "toml" },
      root_markers = { ".taplo.toml", "taplo.toml", ".git" },
    },
  },

  tinymist = {
    config = {
      cmd = { "tinymist" },
      filetypes = { "typst" },
      root_markers = { ".git" },
    },
  },

  ty = {
    config = {
      cmd = { "ty", "server" },
      filetypes = { "python" },
      root_markers = { "ty.toml", "pyproject.toml", "requirements.txt", ".git" },
    },
  },

  vtsls = {
    config = {
      cmd = { "vtsls", "--stdio" },
      filetypes = react_filetypes,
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
    config = {
      cmd = { "yaml-language-server", "--stdio" },
      filetypes = { "yaml", "yaml.docker-compose", "yaml.gitlab" },
      root_markers = { ".git" },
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
    local function map(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = buf, silent = true, desc = desc })
    end

    map("n", "gd", vim.lsp.buf.definition, "Go to definition")
    map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
    map("n", "gr", vim.lsp.buf.references, "References")
    map("n", "gi", vim.lsp.buf.implementation, "Go to implementation")
    map("n", "<leader>lr", vim.lsp.buf.rename, "Rename symbol")
    map("n", "<leader>la", vim.lsp.buf.code_action, "Code action")
    map("n", "<leader>ld", function()
      vim.diagnostic.open_float()
    end, "Hover diagnostic")
    -- Normal mode only so 'g' never intercepts snippet placeholders.
    map("n", "gh", function()
      vim.lsp.buf.typehierarchy()
    end, "Type hierarchy")
    map("", "<leader>lH", function()
      local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = buf })
      vim.lsp.inlay_hint.enable(not enabled, { bufnr = buf })
    end, "Toggle inlay hints")

    local client = vim.lsp.get_client_by_id(args.data.client_id)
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
