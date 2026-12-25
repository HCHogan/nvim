require("snacks").setup({
  bigfile = { enabled = true },
  dashboard = { enabled = false },
  gh = { enabled = true },
  image = { enabled = true },
  input = { enabled = true },
  notifier = { enabled = true },
  lazygit = { enabled = true },
  quickfile = { enabled = true },
  words = { enabled = true },
  indent = {
    enabled = true,
    animate = { enabled = false },
  },
  picker = {
    enabled = true,
    ui_select = true,
    sources = {
      explorer = {
        layout = {
          layout = { width = 30 },
        },
      },
    },
    icons = {
      tree = {
        vertical = "│ ",
        middle = "│ ",
        last = "│ ",
      },
    },
  },
  terminal = {
    enabled = true,
    win = {
      height = 10,
      position = "bottom",
      style = "minimal",
    },
  },
  explorer = {
    enabled = true,
    replace_netrw = true,
  },
})
