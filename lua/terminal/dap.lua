-- Debugging: nvim-dap + nvim-dap-ui (lazy-loaded on DAP keys/commands via lz.n).
local M = {}

local function conditional_breakpoint()
  vim.ui.input({ prompt = "Condition: " }, function(condition)
    if condition then
      require("dap").set_breakpoint(condition)
    end
  end)
end

local function dap_fn(fn)
  return function()
    require("dap")[fn]()
  end
end

-- Key specs registered with lz.n so pressing any DAP key loads nvim-dap + dap-ui on demand.
M.keys = {
  -- Direct F-keys (Ghostty) and tmux terminfo aliases (<F17>/<F21>/<F23>/<F29>).
  { "<F5>", dap_fn("continue"), desc = "Debugger: Start" },
  { "<F17>", dap_fn("terminate"), desc = "Debugger: Stop" },
  { "<S-F5>", dap_fn("terminate"), desc = "Debugger: Stop" },
  { "<F29>", dap_fn("restart_frame"), desc = "Debugger: Restart" },
  { "<C-F5>", dap_fn("restart_frame"), desc = "Debugger: Restart" },
  { "<F6>", dap_fn("pause"), desc = "Debugger: Pause" },
  { "<F9>", dap_fn("toggle_breakpoint"), desc = "Debugger: Toggle Breakpoint" },
  { "<F21>", conditional_breakpoint, desc = "Debugger: Conditional Breakpoint" },
  { "<S-F9>", conditional_breakpoint, desc = "Debugger: Conditional Breakpoint" },
  { "<F10>", dap_fn("step_over"), desc = "Debugger: Step Over" },
  { "<F11>", dap_fn("step_into"), desc = "Debugger: Step Into" },
  { "<F23>", dap_fn("step_out"), desc = "Debugger: Step Out" },
  { "<S-F11>", dap_fn("step_out"), desc = "Debugger: Step Out" },

  { "<leader>db", dap_fn("toggle_breakpoint"), desc = "Toggle Breakpoint (F9)" },
  { "<leader>dB", dap_fn("clear_breakpoints"), desc = "Clear Breakpoints" },
  { "<leader>dc", dap_fn("continue"), desc = "Start/Continue (F5)" },
  { "<leader>dC", conditional_breakpoint, desc = "Conditional Breakpoint (S-F9)" },
  { "<leader>di", dap_fn("step_into"), desc = "Step Into (F11)" },
  { "<leader>do", dap_fn("step_over"), desc = "Step Over (F10)" },
  { "<leader>dO", dap_fn("step_out"), desc = "Step Out (S-F11)" },
  { "<leader>dq", dap_fn("close"), desc = "Close Session" },
  { "<leader>dQ", dap_fn("terminate"), desc = "Terminate Session (S-F5)" },
  { "<leader>dp", dap_fn("pause"), desc = "Pause (F6)" },
  { "<leader>dr", dap_fn("restart_frame"), desc = "Restart (C-F5)" },
  { "<leader>dR", function() require("dap").repl.toggle() end, desc = "Toggle REPL" },
  { "<leader>ds", dap_fn("run_to_cursor"), desc = "Run To Cursor" },
  { "<leader>du", function() require("dapui").toggle() end, desc = "Toggle Debugger UI" },
  { "<leader>dh", function() require("dap.ui.widgets").hover() end, desc = "Debugger Hover" },
  {
    "<leader>dE",
    function()
      vim.ui.input({ prompt = "Expression: " }, function(expr)
        if expr then
          ---@diagnostic disable-next-line: param-type-mismatch
          require("dapui").eval(expr, { enter = true })
        end
      end)
    end,
    desc = "Evaluate Input",
  },
  {
    "<leader>dE",
    function()
      require("dapui").eval()
    end,
    mode = "v",
    desc = "Evaluate Selection",
  },
}

function M.setup()
  local dap = require("dap")
  local dapui = require("dapui")

  local is_darwin = (vim.uv.os_uname() or {}).sysname == "Darwin"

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

  ---@diagnostic disable-next-line: param-type-mismatch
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
end

return M
