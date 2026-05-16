if vim.g.loaded_stats_nvim then return end
vim.g.loaded_stats_nvim = true

-- Auto-setup with defaults when the plugin is loaded.
-- Users who want custom config should call require("stats").setup({...})
-- in their own config BEFORE this file runs, or override after.
-- Plugin managers typically allow controlling load order.
--
-- If the user never calls setup(), we call it here with defaults so that
-- commands and tracking are available without any explicit configuration.
vim.api.nvim_create_autocmd("VimEnter", {
  once     = true,
  callback = function()
    -- Only auto-setup if the user hasn't already called setup()
    local stats = require("stats")
    if not stats._initialized then
      stats.setup()
    end
  end,
})
