local react_filetypes = {
  "javascript",
  "javascriptreact",
  "typescript",
  "typescriptreact",
}

local specs = {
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
  {
    "typst-preview.nvim",
    ft = "typst",
    after = function()
      require("typst-preview").setup({
        dependencies_bin = {
          tinymist = "tinymist",
          websocat = "websocat",
        },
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
      "CodeSnapSaveHighlight",
    },
    after = function()
      require("codesnap").setup({
        has_breadcrumbs = false,
        has_line_number = true,
        mac_window_bar = true,
        save_path = "~/Downloads/",
      })
    end,
  })
end

require("lz.n").load(specs)
