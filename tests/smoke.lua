-- Headless smoke test shared by Nix (`nix run .` / `.#vscode`) and non-Nix (`vim.pack`) runs.
-- Invoke with: nvim --headless -c 'luafile tests/smoke.lua'

local errors = {}

local function fail(msg)
  table.insert(errors, msg)
end

local function check(cond, msg)
  if not cond then
    fail(msg)
  end
end

-- Capture ERROR notifications emitted while exercising plugins.
local orig_notify = vim.notify
vim.notify = function(msg, level, opts)
  if level == vim.log.levels.ERROR then
    fail("vim.notify(ERROR): " .. tostring(msg))
  end
  return orig_notify(msg, level, opts)
end

local ok_all, err_all = xpcall(function()
  check(vim.v.errmsg == "", "startup v:errmsg: " .. tostring(vim.v.errmsg))

  local profile = vim.g.my_profile
  local nix_managed = vim.g.nix_managed == true
  check(profile == "default" or profile == "vscode", "unexpected vim.g.my_profile: " .. tostring(profile))

  -- Core setup shared by both profiles
  check(_G.MiniSurround ~= nil, "mini.surround not loaded")
  check(vim.fn.maparg("ys", "n") ~= "", "mini.surround ys mapping missing")
  check(vim.fn.maparg("s", "n") ~= "", "flash s mapping missing")

  if profile == "vscode" then
    check(package.loaded["flash"] ~= nil, "flash should be eager in vscode profile")
    check(
      package.loaded["nvim-treesitter-textobjects"] ~= nil,
      "nvim-treesitter-textobjects should be eager in vscode profile"
    )
    check(package.loaded["snacks"] == nil, "snacks must not load in vscode profile")
    check(vim.fn.maparg("<leader>ff", "n") ~= "", "vscode <leader>ff mapping missing")
    return
  end

  -- Default terminal profile: eager plugins
  local snacks = require("snacks")
  for _, mod in ipairs({ "bigfile", "quickfile", "gh", "picker", "explorer", "terminal", "notifier", "indent", "words" }) do
    check(snacks.config[mod] and snacks.config[mod].enabled, "snacks." .. mod .. " not enabled")
  end
  check(type(snacks.terminal.focus) == "function", "snacks.terminal.focus missing")
  check(type(snacks.bufdelete.invisible) == "function", "snacks.bufdelete.invisible missing")
  check(type(snacks.picker.gh_pr) == "function", "snacks.picker.gh_pr missing")
  check(type(snacks.picker.gh_issue) == "function", "snacks.picker.gh_issue missing")

  for _, mod in ipairs({ "mini.icons", "mini.pairs", "mini.tabline", "mini.statusline", "evergarden", "lz.n" }) do
    check(package.loaded[mod] ~= nil, "eager module not loaded: " .. mod)
  end

  -- Exercise buffer open: triggers lazy LSP setup, FileType autocmds, Treesitter, and statusline.
  vim.cmd.edit("init.lua")
  local buf = vim.api.nvim_get_current_buf()
  check(vim.bo[buf].filetype == "lua", "expected lua filetype for init.lua, got " .. tostring(vim.bo[buf].filetype))
  check(package.loaded["terminal.lsp"] ~= nil, "terminal.lsp did not load on buffer open")

  local ok_sl, sl_out = pcall(_G.MiniStatusline.active)
  check(ok_sl and type(sl_out) == "string" and #sl_out > 0, "MiniStatusline.active failed: " .. tostring(sl_out))

  if nix_managed then
    check(vim.treesitter.highlighter.active[buf] ~= nil, "treesitter highlighter not active on init.lua")
  end

  -- Load every lazy plugin registered with lz.n to catch broken setup() calls or missing packadd targets.
  local lz = require("lz.n")
  local specs = require("terminal.plugins.lazy")
  local seen = {}
  for _, spec in ipairs(specs) do
    local name = spec[1]
    seen[name] = true
    local ok, err = pcall(lz.trigger_load, name)
    check(ok, "lz.n trigger_load(" .. name .. ") failed: " .. tostring(err))
  end

  -- Plugin-specific config regressions
  vim.wait(300, function()
    return package.loaded["todo-comments.config"] and require("todo-comments.config").loaded == true
  end)
  check(snacks.picker.sources.todo_comments ~= nil, "snacks.picker.sources.todo_comments missing")

  local ss_cfg = require("smart-splits.config")
  check(vim.list_contains(ss_cfg.ignored_filetypes, "snacks_picker_list"), "smart-splits missing snacks_picker_list")
  check(vim.list_contains(ss_cfg.ignored_filetypes, "snacks_picker_input"), "smart-splits missing snacks_picker_input")
  check(ss_cfg.mux.backend == "smart-splits-backend-rex", "smart-splits mux backend mismatch")
  check(ss_cfg.mux.warn_if_unusable == false, "smart-splits warn_if_unusable should be false")
  check(package.loaded["smart-splits-backend-rex"] ~= nil, "smart-splits-backend-rex not loaded")
  for _, entry in ipairs(require("smart-splits.backend").report()) do
    check(entry.status ~= "invalid", "smart-splits backend invalid: " .. tostring(entry.reason))
  end

  check(seen["diffbandit.nvim"] == true, "diffbandit.nvim should be registered")
  check(package.loaded["diffbandit"] ~= nil, "diffbandit.nvim did not load")
  check(vim.fn.exists(":DiffBandit") == 2, ":DiffBandit user command missing")

  if nix_managed then
    check(seen["codesnap.nvim"] == true, "codesnap.nvim should be registered in Nix mode")
    local cs = require("codesnap.static").config
    check(cs.show_line_number == true, "codesnap show_line_number ~= true")
    check(cs.snapshot_config.window.mac_window_bar == true, "codesnap mac_window_bar ~= true")
    check(cs.snapshot_config.code_config.breadcrumbs.enable == false, "codesnap breadcrumbs should be false")
    check(cs.snapshot_config.theme ~= nil, "codesnap default theme missing")
  else
    check(seen["codesnap.nvim"] == nil, "codesnap.nvim must be skipped in non-Nix mode")
  end

  check(vim.v.errmsg == "", "post-test v:errmsg: " .. tostring(vim.v.errmsg))
end, debug.traceback)

if not ok_all then
  fail(err_all)
end

if #errors > 0 then
  io.stderr:write("SMOKE_FAILED:\n")
  for _, e in ipairs(errors) do
    io.stderr:write("  - " .. tostring(e) .. "\n")
  end
  vim.cmd("cq 1")
else
  io.stdout:write(
    string.format(
      "SMOKE_OK profile=%s nix_managed=%s\n",
      tostring(vim.g.my_profile),
      tostring(vim.g.nix_managed == true)
    )
  )
  vim.cmd("qa!")
end
