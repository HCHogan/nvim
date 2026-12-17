-- Highlight on yank
vim.api.nvim_create_autocmd("TextYankPost", {
  group = vim.api.nvim_create_augroup("highlight-yank", { clear = true }),
  desc = "Highlight when yanking (copying) text",
  callback = function()
    (vim.hl.hl_op or vim.hl.on_yank)()
  end,
})

-- Built-in grn/gra/grr/gri/grt/grx overlap with our gr/gi/<leader>lr/<leader>la;
-- removing them avoids waiting timeoutlen (300ms) on every gr press.
for _, key in ipairs({ "grn", "gra", "grr", "gri", "grt", "grx" }) do
  pcall(vim.keymap.del, "n", key)
end

-- Keep statusline segments on Normal bg so Rex's terminalPaddingColor=extend
-- never stretches a colored statusline block into the bottom padding.
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("flat-statusline", { clear = true }),
  callback = function()
    local function get(name)
      return vim.api.nvim_get_hl(0, { name = name, link = false })
    end
    local bg = get("Normal").bg
    for _, name in ipairs({
      "StatusLine",
      "StatusLineNC",
      "MiniStatuslineDevinfo",
      "MiniStatuslineFilename",
      "MiniStatuslineFileinfo",
      "MiniStatuslineInactive",
    }) do
      vim.api.nvim_set_hl(0, name, { fg = get(name).fg, bg = bg })
    end
    for _, mode in ipairs({ "Normal", "Insert", "Visual", "Replace", "Command", "Other" }) do
      local name = "MiniStatuslineMode" .. mode
      local hl = get(name)
      vim.api.nvim_set_hl(0, name, { fg = hl.bg ~= bg and hl.bg or hl.fg, bg = bg, bold = true })
    end
  end,
})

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
      return tonumber(hex, 16) / (16 ^ #hex - 1)
    end
    local luminance = 0.299 * channel(r) + 0.587 * channel(g) + 0.114 * channel(b)
    local background = luminance < 0.5 and "dark" or "light"
    if vim.o.background ~= background then
      vim.o.background = background
    end
  end,
})

vim.cmd.colorscheme("evergarden")
