-- Native Treesitter highlighting, folding, and nvim-treesitter indent.
-- On non-Nix machines with `tree-sitter` CLI available, missing parsers are
-- installed on demand in the background and attached once ready.
local installing = {}

-- Allow ```lean4 fenced blocks in Markdown to reuse the `lean` grammar.
vim.treesitter.language.register("lean", "lean4")

-- Languages where Neovim's built-in indent/*.vim behaves better than treesitter indent.
local skip_ts_indent = {
  haskell = true,
  markdown = true,
  python = true,
  yaml = true,
}

local function attach(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    return false
  end
  if not pcall(vim.treesitter.start, buf) then
    return false
  end
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    vim.wo[win].foldmethod = "expr"
    vim.wo[win].foldexpr = "v:lua.vim.treesitter.foldexpr()"
  end
  if not skip_ts_indent[vim.bo[buf].filetype] then
    vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  end
  return true
end

local function ensure_installed(ft)
  if vim.g.nix_managed or vim.fn.executable("tree-sitter") ~= 1 then
    return
  end
  local lang = vim.treesitter.language.get_lang(ft)
  if not lang or installing[lang] then
    return
  end

  local ok_ts, ts = pcall(require, "nvim-treesitter")
  if not ok_ts or not ts then
    return
  end
  if not vim.list_contains(ts.get_available(), lang) or vim.list_contains(ts.get_installed(), lang) then
    return
  end

  installing[lang] = true
  ts.install({ lang }):await(function(err, ok)
    vim.schedule(function()
      installing[lang] = nil
      if err or not ok then
        return
      end
      -- Invalidate Neovim's runtimepath directory cache so newly created
      -- site/parser and site/queries directories are discovered immediately.
      vim.o.rtp = vim.o.rtp
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "" then
          if vim.treesitter.language.get_lang(vim.bo[buf].filetype) == lang then
            attach(buf)
          end
        end
      end
    end)
  end)
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("treesitter-native", { clear = true }),
  callback = function(args)
    if vim.bo[args.buf].buftype ~= "" then
      return
    end
    if not attach(args.buf) then
      ensure_installed(args.match)
    end
  end,
})
