require("mini.surround").setup()

-- In terminal/dev profiles, flash and treesitter-textobjects are lazy-loaded by lz.n.
-- In VS Code profile, lz.n is not installed so set them up eagerly.
if vim.g.my_profile == "vscode" then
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
