-- Nix wrapper uses a shell script around neovim-unwrapped; report "nvim" so
-- terminal resume restores the wrapped config instead of bare neovim-unwrapped.
vim.g.osc7577 = {
  cmd = "nvim",
}

-- Global OSC 52 clipboard so local, tmux, Rex, and SSH behave identically.
vim.g.clipboard = {
  name = "OSC 52",
  copy = {
    ["+"] = require("vim.ui.clipboard.osc52").copy("+"),
    ["*"] = require("vim.ui.clipboard.osc52").copy("*"),
  },
  paste = {
    ["+"] = require("vim.ui.clipboard.osc52").paste("+"),
    ["*"] = require("vim.ui.clipboard.osc52").paste("*"),
  },
}

vim.o.number = true
vim.o.mouse = "a"
vim.o.showmode = false
vim.o.breakindent = true
vim.o.undofile = true
vim.o.signcolumn = "yes:1"
vim.o.updatetime = 250
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.inccommand = "split"
vim.o.cursorline = true
vim.o.scrolloff = 10
vim.o.laststatus = 3
vim.o.winborder = "rounded"
vim.o.foldlevel = 99
vim.o.foldlevelstart = 99
vim.o.cmdheight = 0
-- cmdheight = 0 hides the default last line; route showcmd into statusline (%S).
vim.o.showcmdloc = "statusline"
-- Add "A" (skip swap E325 prompt that breaks snacks picker jumps) and "W" (no "written").
vim.opt.shortmess:append("AW")
vim.o.fillchars = "eob: "

vim.diagnostic.config({
  virtual_lines = false,
  virtual_text = true,
  severity_sort = true,
  float = { source = "if_many" },
  underline = { severity = vim.diagnostic.severity.ERROR },
  signs = {
    numhl = {
      [vim.diagnostic.severity.ERROR] = "DiagnosticError",
      [vim.diagnostic.severity.WARN] = "DiagnosticWarn",
      [vim.diagnostic.severity.INFO] = "DiagnosticInfo",
      [vim.diagnostic.severity.HINT] = "DiagnosticHint",
    },
    -- Empty strings suppress sign icons so diagnostic signs never hide gitsigns
    -- in our 1-column signcolumn; line numbers carry severity color via numhl.
    text = {
      [vim.diagnostic.severity.ERROR] = "",
      [vim.diagnostic.severity.WARN] = "",
      [vim.diagnostic.severity.INFO] = "",
      [vim.diagnostic.severity.HINT] = "",
    },
  },
})

-- Built-in optional packages (:Undotree and :DiffTool).
vim.cmd.packadd("nvim.undotree")
vim.cmd.packadd("nvim.difftool")
