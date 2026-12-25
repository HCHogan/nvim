-- Java (jdtls): lazy-loaded on `ft = "java"` via lz.n.
local M = {}

local function collect_java_bundles()
  local bundles = {}
  local java_debug = vim.env.NVIM_JAVA_DEBUG_DIR
  if java_debug and java_debug ~= "" then
    vim.list_extend(bundles, vim.fn.glob(java_debug .. "/com.microsoft.java.debug.plugin-*.jar", false, true))
  end

  local java_test = vim.env.NVIM_JAVA_TEST_DIR
  if java_test and java_test ~= "" then
    local excluded = {
      "com.microsoft.java.test.runner-jar-with-dependencies.jar",
      "jacocoagent.jar",
    }
    for _, jar in ipairs(vim.fn.glob(java_test .. "/*.jar", false, true)) do
      if not vim.tbl_contains(excluded, vim.fn.fnamemodify(jar, ":t")) then
        table.insert(bundles, jar)
      end
    end
  end

  return bundles
end

function M.setup()
  vim.lsp.config("jdtls", {
    cmd = function(dispatchers, config)
      local root = config.root_dir or vim.fn.getcwd()
      local workspace = vim.fn.stdpath("cache") .. "/jdtls/" .. vim.fn.sha256(root)
      return vim.lsp.rpc.start({ "jdtls", "-data", workspace }, dispatchers, {
        cwd = root,
      })
    end,
    root_markers = {
      { "gradlew", "mvnw", "settings.gradle", "settings.gradle.kts" },
      { "build.gradle", "build.gradle.kts", "pom.xml" },
      ".git",
    },
    init_options = {
      bundles = collect_java_bundles(),
    },
    settings = {
      java = {
        configuration = { updateBuildConfiguration = "interactive" },
        eclipse = { downloadSources = true },
        maven = { downloadSources = true },
        signatureHelp = { enabled = true },
        sources = {
          organizeImports = {
            starThreshold = 9999,
            staticStarThreshold = 9999,
          },
        },
      },
    },
  })

  -- Clean long jdt:// Javadoc links out of hover popups before rendering.
  vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("jdtls-hover", { clear = true }),
    desc = "Hover for jdtls without jdt:// link targets",
    callback = function(args)
      local client = vim.lsp.get_client_by_id(args.data.client_id)
      if not client or client.name ~= "jdtls" then
        return
      end
      local buf_key = vim.fn.has("nvim-0.13") == 1 and "buf" or "buffer"
      vim.keymap.set("n", "K", function()
        local params = vim.lsp.util.make_position_params(0, client.offset_encoding)
        client:request("textDocument/hover", params, function(err, result)
          if err or not (result and result.contents) then
            return
          end
          local md = table.concat(vim.lsp.util.convert_input_to_markdown_lines(result.contents), "\n")
          md = md:gsub("%[([^%]]*)%]%b()", "%1"):gsub("\\([<>])", "%1")
          vim.lsp.util.open_floating_preview(vim.split(vim.trim(md), "\n"), "markdown", {
            focus_id = "textDocument/hover",
          })
        end, args.buf)
      end, { [buf_key] = args.buf, desc = "Hover documentation" })
    end,
  })

  if vim.fn.executable("jdtls") == 1 then
    vim.lsp.enable("jdtls")
  end
end

return M
