-- Neovim 0.13 native Treesitter highlighting, folding, and nvim-treesitter indent.
vim.treesitter.language.register("markdown", {
  "blink-cmp-documentation",
  "blink-cmp-signature",
})

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("treesitter-native", { clear = true }),
  callback = function(args)
    if vim.bo[args.buf].buftype ~= "" then
      return
    end
    local ok = pcall(vim.treesitter.start, args.buf)
    if not ok then
      return
    end
    vim.wo[0][0].foldmethod = "expr"
    vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
    vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  end,
})
