-- Debugging: nvim-dap + nvim-dap-ui (macOS: xcrun lldb-dap, Linux: codelldb).
local dap = require("dap")
local dapui = require("dapui")

local is_darwin = vim.uv.os_uname().sysname == "Darwin"

local signs = {
  DapBreakpoint = { text = "", texthl = "DiagnosticInfo" },
  DapBreakpointCondition = { text = "", texthl = "DiagnosticInfo" },
  DapBreakpointRejected = { text = "", texthl = "DiagnosticError" },
  DapLogPoint = { text = "󰛿", texthl = "DiagnosticInfo" },
  DapStopped = { text = "󰁕", texthl = "DiagnosticWarn" },
}
for name, opts in pairs(signs) do
  vim.fn.sign_define(name, opts)
end

local lldb_dap = {
  type = "executable",
  command = "/usr/bin/xcrun",
  args = { "lldb-dap" },
}

local codelldb_cmd = vim.env.NVIM_CODELLDB_PATH or (vim.fn.executable("codelldb") == 1 and "codelldb" or nil)
local codelldb_server = codelldb_cmd
  and {
    type = "server",
    port = "${port}",
    executable = {
      command = codelldb_cmd,
      args = { "--port", "${port}" },
    },
  }

local lldb_adapter = is_darwin and "lldb-dap" or "codelldb"
if is_darwin then
  dap.adapters["lldb-dap"] = lldb_dap
elseif codelldb_server then
  dap.adapters.codelldb = codelldb_server
end

local lldb_configurations = {
  {
    name = "Launch executable",
    type = lldb_adapter,
    request = "launch",
    program = function()
      return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
    end,
    cwd = "${workspaceFolder}",
    stopOnEntry = false,
  },
  {
    name = "Attach to process",
    type = lldb_adapter,
    request = "attach",
    pid = require("dap.utils").pick_process,
    cwd = "${workspaceFolder}",
  },
}

dap.configurations.c = lldb_configurations
dap.configurations.cpp = lldb_configurations

-- Merge DAP config into rustaceanvim (defined in lua/terminal/lang.lua).
if type(vim.g.rustaceanvim) == "table" then
  local rust_cfg = vim.deepcopy(vim.g.rustaceanvim)
  if is_darwin then
    rust_cfg.dap = {
      adapter = {
        type = "executable",
        name = "lldb",
        command = lldb_dap.command,
        args = lldb_dap.args,
      },
      configuration = {
        name = "Rust debug client",
        type = "lldb",
        request = "launch",
        stopOnEntry = false,
        -- Avoid integratedTerminal timeout on macOS lldb-dap.
        console = "internalConsole",
      },
    }
  elseif codelldb_server then
    rust_cfg.dap = { adapter = codelldb_server }
  end
  vim.g.rustaceanvim = rust_cfg
end

dapui.setup({
  floating = { border = "rounded" },
})

-- Auto-open/close dap-ui; include disconnect for java-debug which skips terminated/exited.
dap.listeners.after.event_initialized.dapui_config = function()
  dapui.open()
end
dap.listeners.before.event_terminated.dapui_config = function()
  dapui.close()
end
dap.listeners.before.event_exited.dapui_config = function()
  dapui.close()
end
dap.listeners.after.disconnect.dapui_config = function()
  dapui.close()
end

local function conditional_breakpoint()
  vim.ui.input({ prompt = "Condition: " }, function(condition)
    if condition then
      dap.set_breakpoint(condition)
    end
  end)
end

local function map_fkeys(keys, fn, desc)
  for _, key in ipairs(keys) do
    vim.keymap.set("n", key, fn, { desc = desc })
  end
end

local function leader(key, fn, desc)
  vim.keymap.set("n", "<leader>d" .. key, fn, { desc = desc })
end

-- Map both direct F-keys (Ghostty) and tmux terminfo aliases (<F17>/<F21>/<F23>/<F29>).
map_fkeys({ "<F5>" }, function() dap.continue() end, "Debugger: Start")
map_fkeys({ "<F17>", "<S-F5>" }, function() dap.terminate() end, "Debugger: Stop")
map_fkeys({ "<F29>", "<C-F5>" }, function() dap.restart_frame() end, "Debugger: Restart")
map_fkeys({ "<F6>" }, function() dap.pause() end, "Debugger: Pause")
map_fkeys({ "<F9>" }, function() dap.toggle_breakpoint() end, "Debugger: Toggle Breakpoint")
map_fkeys({ "<F21>", "<S-F9>" }, conditional_breakpoint, "Debugger: Conditional Breakpoint")
map_fkeys({ "<F10>" }, function() dap.step_over() end, "Debugger: Step Over")
map_fkeys({ "<F11>" }, function() dap.step_into() end, "Debugger: Step Into")
map_fkeys({ "<F23>", "<S-F11>" }, function() dap.step_out() end, "Debugger: Step Out")

leader("b", function() dap.toggle_breakpoint() end, "Toggle Breakpoint (F9)")
leader("B", function() dap.clear_breakpoints() end, "Clear Breakpoints")
leader("c", function() dap.continue() end, "Start/Continue (F5)")
leader("C", conditional_breakpoint, "Conditional Breakpoint (S-F9)")
leader("i", function() dap.step_into() end, "Step Into (F11)")
leader("o", function() dap.step_over() end, "Step Over (F10)")
leader("O", function() dap.step_out() end, "Step Out (S-F11)")
leader("q", function() dap.close() end, "Close Session")
leader("Q", function() dap.terminate() end, "Terminate Session (S-F5)")
leader("p", function() dap.pause() end, "Pause (F6)")
leader("r", function() dap.restart_frame() end, "Restart (C-F5)")
leader("R", function() dap.repl.toggle() end, "Toggle REPL")
leader("s", function() dap.run_to_cursor() end, "Run To Cursor")
leader("u", function() dapui.toggle() end, "Toggle Debugger UI")
leader("h", function() require("dap.ui.widgets").hover() end, "Debugger Hover")
leader("E", function()
  vim.ui.input({ prompt = "Expression: " }, function(expr)
    if expr then
      dapui.eval(expr, { enter = true })
    end
  end)
end, "Evaluate Input")
vim.keymap.set("v", "<leader>dE", function()
  dapui.eval()
end, { desc = "Evaluate Selection" })
