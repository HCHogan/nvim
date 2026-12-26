local Snacks = require("snacks")

Snacks.setup({
  bigfile = { enabled = true },
  dashboard = { enabled = false },
  gh = { enabled = true },
  image = {
    enabled = true,
    doc = {
      max_width = 120,
    },
    math = {
      latex = {
        font_size = "normalsize",
        tpl = [[
          \documentclass[varwidth=100cm,border=2pt,12pt]{standalone}
          \usepackage{${packages}}
          \usepackage{iftex}
          \ifXeTeX
            \usepackage{newcomputermodern}
            \usepackage{xeCJK}
            \setCJKmainfont{FandolHei-Regular.otf}[BoldFont=FandolHei-Bold.otf]
          \else
            \usepackage[T1]{fontenc}
            \usepackage{mlmodern}
          \fi
          \begin{document}
          ${header}
          { \${font_size} \selectfont
            \color[HTML]{${color}}
          ${content}}
          \end{document}]],
      },
    },
  },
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

-- Skip inline math inside Markdown pipe tables so render-markdown.nvim keeps
-- column borders aligned (snacks.image conceals math asynchronously).
-- Automatically show a hover float when the cursor moves onto table math.
local image_doc = Snacks.image.doc

---@param buf integer
---@param row integer 0-indexed
---@param col integer 0-indexed
---@return boolean
local function in_pipe_table(buf, row, col)
  local ok, node = pcall(vim.treesitter.get_node, {
    bufnr = buf,
    pos = { row, col },
    lang = "markdown",
  })
  if ok and node then
    local cur = node ---@type TSNode?
    while cur do
      if cur:type() == "pipe_table" then
        return true
      end
      cur = cur:parent()
    end
  end
  return false
end

local orig_find_visible = image_doc.find_visible
image_doc.find_visible = function(buf, cb)
  ---@cast buf integer
  return orig_find_visible(buf, function(imgs)
    if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype == "markdown" then
      imgs = vim.tbl_filter(function(img)
        if img.type ~= "math" or not img.pos then
          return true
        end
        return not in_pipe_table(buf, math.floor(img.pos[1]) - 1, math.floor(img.pos[2]))
      end, imgs)
    end
    return cb(imgs)
  end)
end

-- Fix upstream off-by-one: doc.find passes 1-indexed {from, to} to 0-indexed
-- parser:parse, so from = cursor[1] skips the cursor line when unparsed; also
-- check cursor[1] == range[1] for single-line matches.
image_doc.at_cursor = function(cb)
  local cursor = vim.api.nvim_win_get_cursor(0)
  local buf = vim.api.nvim_get_current_buf()
  image_doc.find(buf, function(imgs)
    for _, img in ipairs(imgs) do
      local range = img.range
      if range then
        if
          (range[1] == range[3] and cursor[1] == range[1] and cursor[2] >= range[2] and cursor[2] <= range[4])
          or (range[1] ~= range[3] and cursor[1] >= range[1] and cursor[1] <= range[3])
        then
          return cb(img.src, img.pos)
        end
      end
    end
    cb()
  end, { from = math.max(cursor[1] - 1, 1), to = cursor[1] + 1 })
end

vim.api.nvim_create_autocmd("CursorMoved", {
  group = vim.api.nvim_create_augroup("snacks-image-table-hover", { clear = true }),
  callback = function(ev)
    if vim.bo[ev.buf].filetype ~= "markdown" or vim.fn.mode() ~= "n" then
      return
    end
    if not Snacks.image.supports_terminal() then
      return
    end
    local cursor = vim.api.nvim_win_get_cursor(0)
    if in_pipe_table(ev.buf, cursor[1] - 1, cursor[2]) then
      image_doc.hover()
    end
  end,
})
