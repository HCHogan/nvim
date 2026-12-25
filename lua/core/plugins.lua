-- vim-surround style: `s` is flash's, and any `s`-prefixed mapping would make
-- every flash jump wait for timeoutlen.
require("mini.surround").setup({
  mappings = {
    add = "ys",
    delete = "ds",
    replace = "cs",
    find = "",
    find_left = "",
    highlight = "",
    update_n_lines = "",
    suffix_last = "",
    suffix_next = "",
  },
})
-- `ys` in Visual mode would make `y` wait too; add surrounding with `gs` there.
vim.keymap.del("x", "ys")
vim.keymap.set("x", "gs", [[:<C-u>lua MiniSurround.add("visual")<CR>]], { silent = true, desc = "Add surrounding" })
vim.keymap.set("n", "yss", "ys_", { remap = true, desc = "Surround line" })

-- In terminal/dev profiles, flash and treesitter-textobjects are lazy-loaded by lz.n.
-- In VS Code profile, lz.n is not installed so set them up eagerly.
if vim.g.my_profile == "vscode" then
  ---@diagnostic disable-next-line: undefined-field
  require("flash").setup({})
  require("nvim-treesitter-textobjects").setup({
    select = {
      lookahead = true,
      include_surrounding_whitespace = false,
    },
    move = {
      set_jumps = true,
    },
  })
end
