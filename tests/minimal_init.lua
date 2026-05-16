-- Minimal init for running tests with plenary.busted.
-- Adjust the paths below to match where your plugins are installed.

local plugin_root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h:h")
vim.opt.rtp:prepend(plugin_root)

-- Try common plugin manager locations for plenary.nvim and sqlite.lua
local function try_add(path)
  if vim.fn.isdirectory(path) == 1 then
    vim.opt.rtp:prepend(path)
    return true
  end
  return false
end

local data = vim.fn.stdpath("data")

local candidates = {
  -- lazy.nvim
  data .. "/lazy/plenary.nvim",
  data .. "/lazy/sqlite.lua",
  -- packer
  data .. "/site/pack/packer/start/plenary.nvim",
  data .. "/site/pack/packer/start/sqlite.lua",
  -- vim-plug / manual
  vim.fn.expand("~/.local/share/nvim/site/pack/plugins/start/plenary.nvim"),
  vim.fn.expand("~/.local/share/nvim/site/pack/plugins/start/sqlite.lua"),
}

for _, p in ipairs(candidates) do
  try_add(p)
end
