local map = vim.keymap.set

-- flash and treesitter-textobjects are lz.n-lazy in the terminal profile until
-- DeferredUIEnter; load them on demand so a key pressed right after startup works.
local function lazy_require(plugin, module)
  if vim.g.my_profile ~= "vscode" then
    require("lz.n").trigger_load(plugin)
  end
  return require(module)
end

map("n", "<Esc>", "<Cmd>nohlsearch<CR>", { desc = "Clear search highlight" })

-- Flash
map({ "n", "x", "o" }, "s", function()
  lazy_require("flash.nvim", "flash").jump()
end, { desc = "Flash" })
map({ "n", "x", "o" }, "S", function()
  lazy_require("flash.nvim", "flash").treesitter()
end, { desc = "Flash Treesitter" })
map("o", "r", function()
  lazy_require("flash.nvim", "flash").remote()
end, { desc = "Remote Flash" })
map({ "o", "x" }, "R", function()
  lazy_require("flash.nvim", "flash").treesitter_search()
end, { desc = "Treesitter Search" })
map("c", "<C-s>", function()
  lazy_require("flash.nvim", "flash").toggle()
end, { desc = "Toggle Flash Search" })

-- Treesitter textobjects (select)
map({ "x", "o" }, "af", function()
  lazy_require("nvim-treesitter-textobjects", "nvim-treesitter-textobjects.select").select_textobject("@function.outer", "textobjects")
end, { desc = "Around function" })
map({ "x", "o" }, "if", function()
  lazy_require("nvim-treesitter-textobjects", "nvim-treesitter-textobjects.select").select_textobject("@function.inner", "textobjects")
end, { desc = "Inside function" })
map({ "x", "o" }, "ac", function()
  lazy_require("nvim-treesitter-textobjects", "nvim-treesitter-textobjects.select").select_textobject("@class.outer", "textobjects")
end, { desc = "Around class" })
map({ "x", "o" }, "ic", function()
  lazy_require("nvim-treesitter-textobjects", "nvim-treesitter-textobjects.select").select_textobject("@class.inner", "textobjects")
end, { desc = "Inside class" })

-- Treesitter textobjects (move)
map({ "n", "x", "o" }, "]m", function()
  lazy_require("nvim-treesitter-textobjects", "nvim-treesitter-textobjects.move").goto_next_start("@function.outer", "textobjects")
end, { desc = "Next function start" })
map({ "n", "x", "o" }, "[m", function()
  lazy_require("nvim-treesitter-textobjects", "nvim-treesitter-textobjects.move").goto_previous_start("@function.outer", "textobjects")
end, { desc = "Previous function start" })
map({ "n", "x", "o" }, "]]", function()
  lazy_require("nvim-treesitter-textobjects", "nvim-treesitter-textobjects.move").goto_next_start("@class.outer", "textobjects")
end, { desc = "Next class start" })
map({ "n", "x", "o" }, "[[", function()
  lazy_require("nvim-treesitter-textobjects", "nvim-treesitter-textobjects.move").goto_previous_start("@class.outer", "textobjects")
end, { desc = "Previous class start" })
