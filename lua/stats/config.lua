local M = {}

M.defaults = {
  db_path = vim.fn.stdpath("data") .. "/stats.nvim/stats.db",
  ignored_filetypes = { "NvimTree", "TelescopePrompt", "lazy", "mason", "help", "dashboard" },
  ignored_buftypes  = { "nofile", "terminal", "prompt", "quickfix" },
  flush_interval    = 30,
}

M.options = {}

function M.setup(user_config)
  M.options = vim.tbl_deep_extend("force", M.defaults, user_config or {})
end

return M
