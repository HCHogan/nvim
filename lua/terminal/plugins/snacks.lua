local Snacks = require("snacks")

Snacks.setup({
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
            local file = item.file or ""
            local name = vim.fn.fnamemodify(file, ":t")
            name = name == "" and file or name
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

          -- Order right-aligned badges consistently: diagnostics -> git status -> dir chevron.
          local diag_right, git_right = {}, {}
          for i = #ret, 1, -1 do
            local vt = ret[i].virt_text
            if ret[i].virt_text_pos == "right_align" and vt then
              local hl = vt[1] and vt[1][2] or ""
              local target = hl:match("^Diagnostic") and diag_right or git_right
              for j = #vt, 1, -1 do
                table.insert(target, 1, vt[j])
              end
              table.remove(ret, i)
            end
          end

          local right = {}
          local function append_right(chunks)
            if #chunks == 0 then
              return
            end
            if #right > 0 and right[#right][1]:sub(-1) ~= " " then
              right[#right + 1] = { " " }
            end
            vim.list_extend(right, chunks)
          end
          append_right(diag_right)
          append_right(git_right)
          if item.dir then
            append_right({ { item.open and " " or " ", "SnacksPickerTree" } })
          end
          if #right > 0 then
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
