-- Entry point for all three variants (dev, lite, vscode), both Nix-managed and standalone.
-- On Nix, nix/mkNeovim.nix pre-sets vim.g.nix_managed, vim.g.my_profile, and vim.g.my_config_dir.
local profile = vim.g.my_profile
  or vim.env.NVIM_PROFILE
  or (vim.g.vscode and "vscode" or "lite")
vim.g.my_profile = profile

local config_dir = vim.g.my_config_dir or vim.fn.stdpath("config")
vim.g.my_config_dir = config_dir

-- Non-Nix bootstrap via Neovim 0.12/0.13 built-in vim.pack.
if not vim.g.nix_managed then
  -- Keep the machine-local lockfile out of stdpath('config') so git status stays clean.
  pcall(function()
    vim.o.packlockfile = vim.fs.joinpath(vim.fn.stdpath("state"), "nvim-pack-lock.json")
  end)

  local ok, lock_entries = pcall(require, "plugins_lock")
  if ok and type(lock_entries) == "table" then
    local wanted_groups = { core = true }
    if profile ~= "vscode" then
      wanted_groups.terminal = true
    end
    if profile == "dev" then
      wanted_groups.dev = true
    end

    local eager_specs = {}
    local lazy_specs = {}
    for _, item in ipairs(lock_entries) do
      if wanted_groups[item.group] then
        local spec = {
          name = item.name,
          src = item.src,
          version = item.version,
        }
        local is_lazy = item.lazy and not (profile == "vscode" and item.vscode_eager)
        if is_lazy then
          table.insert(lazy_specs, spec)
        else
          table.insert(eager_specs, spec)
        end
      end
    end

    if #eager_specs > 0 then
      vim.pack.add(eager_specs, { confirm = false })
    end
    if #lazy_specs > 0 then
      vim.pack.add(lazy_specs, {
        confirm = false,
        load = function() end,
      })
    end
  end
end

require("core")

if profile == "vscode" then
  require("vscode")
  return
end

require("terminal")

if profile == "dev" then
  require("dev")
end
