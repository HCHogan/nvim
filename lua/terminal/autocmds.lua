-- Highlight on yank
vim.api.nvim_create_autocmd("TextYankPost", {
  group = vim.api.nvim_create_augroup("highlight-yank", { clear = true }),
  desc = "Highlight when yanking (copying) text",
  callback = function()
    ---@diagnostic disable-next-line: deprecated
    (vim.hl.hl_op or vim.hl.on_yank)()
  end,
})

-- Built-in grn/gra/grr/gri/grt/grx overlap with our gr/gi/<leader>lr/<leader>la;
-- removing them avoids waiting timeoutlen (300ms) on every gr press.
for _, key in ipairs({ "grn", "gra", "grr", "gri", "grt", "grx" }) do
  pcall(vim.keymap.del, "n", key)
end

-- Follow terminal light/dark switches (DEC 2031 -> OSC 11) and select the
-- matching evergarden variant right before each colorscheme reload.
vim.api.nvim_create_autocmd("ColorSchemePre", {
  group = vim.api.nvim_create_augroup("evergarden-variant", { clear = true }),
  pattern = "evergarden",
  callback = function()
    require("evergarden").setup({
      theme = {
        variant = vim.o.background == "light" and "summer" or "winter",
        accent = "green",
      },
      editor = {
        transparent_background = false,
      },
      style = {
        types = {},
        keyword = {},
        search = { "reverse", "bold" },
        incsearch = { "reverse", "bold" },
      },
    })
  end,
})

vim.api.nvim_create_autocmd("TermResponse", {
  group = vim.api.nvim_create_augroup("background-follows-terminal", { clear = true }),
  nested = true,
  callback = function(ev)
    local r, g, b = ev.data.sequence:match("^\27%]11;rgb:(%x+)/(%x+)/(%x+)")
    if not r then
      return
    end
    local function channel(hex)
      return (tonumber(hex, 16) or 0) / (16 ^ #hex - 1)
    end
    local luminance = 0.299 * channel(r) + 0.587 * channel(g) + 0.114 * channel(b)
    local background = luminance < 0.5 and "dark" or "light"
    if vim.o.background ~= background then
      vim.o.background = background
    end
  end,
})

vim.cmd.colorscheme("evergarden")
