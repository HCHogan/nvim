-- Full terminal Neovim setup (loaded by the default profile).
require("terminal.options")
require("terminal.keymaps")
require("terminal.autocmds")
require("terminal.treesitter")
require("terminal.plugins")
require("terminal.lang")

-- Defer LSP server configuration until the first buffer is opened or typed.
vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile", "FileType" }, {
  group = vim.api.nvim_create_augroup("terminal-lsp-lazy", { clear = true }),
  once = true,
  callback = function()
    require("terminal.lsp")
  end,
})
