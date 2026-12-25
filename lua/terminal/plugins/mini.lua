local MiniIcons = require("mini.icons")
MiniIcons.setup()
MiniIcons.mock_nvim_web_devicons()

require("mini.pairs").setup()

local MiniTabline = require("mini.tabline")
MiniTabline.setup({
  -- jdt:// buffer names are full URIs where :t stops on query params; take the path segment before ?.
  format = function(buf_id, label)
    local name = vim.api.nvim_buf_get_name(buf_id)
    label = name:match("^jdt://[^?]*/([^/?]+)") or label
    return MiniTabline.default_format(buf_id, label)
  end,
})

local MiniStatusline = require("mini.statusline")
MiniStatusline.setup({
  use_icons = true,
  content = {
    active = function()
      local mode, mode_hl = MiniStatusline.section_mode({ trunc_width = 120 })
      mode = mode:upper()
      local git = MiniStatusline.section_git({ trunc_width = 40 })
      local diagnostics = MiniStatusline.section_diagnostics({ trunc_width = 75 })

      local function git_diff()
        if MiniStatusline.is_truncated(75) then
          return ""
        end
        local summary = vim.b.gitsigns_status
        if not summary or summary == "" then
          return ""
        end
        return " " .. summary
      end

      local function search()
        local count = MiniStatusline.section_searchcount({ trunc_width = 75 })
        return count ~= "" and (" " .. count) or ""
      end

      local function dap_status()
        if not package.loaded.dap or MiniStatusline.is_truncated(75) then
          return ""
        end
        local status = require("dap").status()
        return status ~= "" and (" " .. status) or ""
      end

      local function lsp_client()
        if MiniStatusline.is_truncated(100) then
          return ""
        end
        local buf_clients = vim.lsp.get_clients({ bufnr = 0 })
        if #buf_clients == 0 then
          return ""
        end

        local names = {}
        for _, client in pairs(buf_clients) do
          table.insert(names, client.name)
        end

        return " " .. table.concat(names, ", ")
      end

      local function macro()
        local recording_register = vim.fn.reg_recording()
        if recording_register == "" then
          return ""
        end

        return "⏺ @" .. recording_register
      end

      local function file_format()
        local parts = {}
        local fenc = vim.bo.fileencoding
        if fenc ~= "" and fenc ~= "utf-8" then
          table.insert(parts, fenc)
        end
        if vim.bo.bomb then
          table.insert(parts, "bom")
        end
        if vim.bo.fileformat ~= "unix" then
          table.insert(parts, vim.bo.fileformat)
        end
        return table.concat(parts, " ")
      end

      return MiniStatusline.combine_groups({
        { hl = mode_hl, strings = { mode } },
        { hl = "MiniStatuslineDevinfo", strings = { git, git_diff() } },
        "%<",
        { hl = "MiniStatuslineFilename", strings = { "%=" } },
        { hl = "MiniStatuslineFilename", strings = { diagnostics } },
        "%=",
        -- %S is never an empty string, so in Fileinfo it would leave a blank gray block.
        { hl = "MiniStatuslineFilename", strings = { "%S" } },
        { hl = "MiniStatuslineDevinfo", strings = { search(), dap_status() } },
        { hl = "MiniStatuslineFileinfo", strings = { file_format(), lsp_client() } },
        { hl = mode_hl, strings = { macro() } },
        "%#" .. mode_hl .. "# ",
      })
    end,
  },
})
