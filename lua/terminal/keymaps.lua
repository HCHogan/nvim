local map = vim.keymap.set

map("n", "<leader>c", function()
  require("snacks").bufdelete()
end, { desc = "Delete buffer" })
map("n", "<leader>C", function()
  require("snacks").bufdelete.invisible()
end, { desc = "Delete invisible buffers" })
map("n", "<leader>/", "gcc", { remap = true, desc = "Toggle comment line" })
map("v", "<leader>/", "gc", { remap = true, desc = "Toggle comment" })
map("n", "<leader>q", "<Cmd>q<CR>", { desc = "Quit window" })
map("n", "<leader>Q", "<Cmd>qa!<CR>", { desc = "Quit all without saving" })
map("n", "<leader>w", "<Cmd>w<CR>", { desc = "Save file" })

-- Screen-line movement when no count is given; buffer-line movement with count.
map({ "n", "x", "o" }, "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, desc = "Down (screen line)" })
map({ "n", "x", "o" }, "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, desc = "Up (screen line)" })

-- Terminal
map({ "n", "t" }, "<M-m>", function()
  require("snacks").terminal.focus()
end, { desc = "Toggle terminal" })
map("n", "<leader>th", function()
  require("snacks").terminal.focus()
end, { desc = "Toggle terminal" })
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

-- Window navigation
map("n", "<C-h>", "<C-w><C-h>", { desc = "Move focus to the left window" })
map("n", "<C-l>", "<C-w><C-l>", { desc = "Move focus to the right window" })
map("n", "<C-j>", "<C-w><C-j>", { desc = "Move focus to the lower window" })
map("n", "<C-k>", "<C-w><C-k>", { desc = "Move focus to the upper window" })

-- Quick per-buffer indent width override (>0 expandtab, <0 hard tabs)
map("n", "<leader>ui", function()
  local ok, input = pcall(vim.fn.input, "Set indent value (>0 expandtab, <=0 noexpandtab): ")
  if not ok then
    return
  end

  local indent = tonumber(input)
  if not indent or indent == 0 then
    return
  end

  vim.bo.expandtab = indent > 0
  indent = math.abs(indent)
  vim.bo.tabstop = indent
  vim.bo.softtabstop = indent
  vim.bo.shiftwidth = indent
end, { desc = "Set indent width" })

-- Snacks pickers, explorer & lazygit
map("n", "<leader>f<space>", function()
  require("snacks").picker.smart()
end, { desc = "Smart find files" })
map("n", "<leader>fb", function()
  require("snacks").picker.buffers()
end, { desc = "Buffers" })
map("n", "<leader>fr", function()
  require("snacks").picker.recent()
end, { desc = "Recent files" })
map("n", "<leader>ff", function()
  require("snacks").picker.files()
end, { desc = "Find files" })
map("n", "<leader>fw", function()
  require("snacks").picker.grep()
end, { desc = "Grep files" })
map("n", "<leader>fi", function()
  require("snacks").picker.icons()
end, { desc = "Icons" })
map("n", "<leader>fk", function()
  require("snacks").picker.keymaps()
end, { desc = "Keymaps" })
map("n", "<leader>fu", function()
  require("snacks").picker.undo()
end, { desc = "Undo history" })
map("n", "<leader>fs", function()
  require("snacks").picker.lsp_workspace_symbols()
end, { desc = "LSP symbols" })
map("n", "<leader>ft", function()
  require("lz.n").trigger_load("todo-comments.nvim")
  require("snacks").picker.pick("todo_comments")
end, { desc = "Todo comments" })
map("n", "<leader>fgp", function()
  require("snacks").picker.gh_pr()
end, { desc = "GitHub PRs" })
map("n", "<leader>fgi", function()
  require("snacks").picker.gh_issue()
end, { desc = "GitHub Issues" })
map("n", "<leader>g", function()
  require("snacks").lazygit()
end, { desc = "Lazygit" })
map("n", "<leader>e", function()
  require("snacks").explorer()
end, { desc = "Explorer" })
map("n", "<leader>lD", function()
  require("snacks").picker.diagnostics()
end, { desc = "Diagnostics" })
