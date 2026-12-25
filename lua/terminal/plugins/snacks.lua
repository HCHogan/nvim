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
        format = function(item, picker)
          -- Workspace root: render as a full-width header bar with its own icon.
          if not item.parent then
            local name = vim.fn.fnamemodify(item.file, ":t")
            name = name == "" and item.file or name
            return {
              { col = 0, line_hl_group = "MiniStatuslineFileinfo" },
              { "󱉭 ", "MiniStatuslineFileinfo", virtual = true },
              { name, "SnacksPickerBold", field = "file" },
            }
          end

          -- Top-level entries sit flush left; nested levels use subtle vertical guides.
          local depth = 0
          local p = item.parent
          while p and p.parent do
            depth = depth + 1
            p = p.parent
          end

          local ret = Snacks.picker.format.file(item, picker)
          for i, seg in ipairs(ret) do
            if seg[2] == "SnacksPickerTree" then
              if depth > 0 then
                ret[i] = { string.rep("│ ", depth), "SnacksPickerTree" }
              else
                table.remove(ret, i)
              end
              break
            end
          end

          if item.dir then
            -- Merge existing right_align extmarks (git status, diagnostics) to the left of the chevron
            -- so every directory chevron stays locked to the rightmost column.
            local right = {}
            for i = #ret, 1, -1 do
              if ret[i].virt_text_pos == "right_align" then
                for j = #ret[i].virt_text, 1, -1 do
                  table.insert(right, 1, ret[i].virt_text[j])
                end
                table.remove(ret, i)
              end
            end
            if #right > 0 and right[#right][1]:sub(-1) ~= " " then
              right[#right + 1] = { " " }
            end
            right[#right + 1] = { item.open and " " or " ", "SnacksPickerTree" }
            ret[#ret + 1] = {
              col = 0,
              virt_text = right,
              virt_text_pos = "right_align",
              hl_mode = "combine",
            }
          end
          return ret
        end,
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
