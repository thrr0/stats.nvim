local M = {}

local config  = require("stats.config")
local storage = require("stats.storage")
local tracker = require("stats.tracker")
local session = require("stats.session")
local ui      = require("stats.ui")
local util    = require("stats.util")

function M.setup(user_config)
  M._initialized = true
  config.setup(user_config)
  storage.setup()
  tracker.setup()

  vim.api.nvim_create_user_command("StatsShow", function()
    ui.show()
  end, { desc = "Open stats.nvim floating dashboard" })

  vim.api.nvim_create_user_command("StatsToday", function()
    local rows = storage.get_today()
    local duration, keystrokes, words = 0, 0, 0
    for _, row in ipairs(rows) do
      duration   = duration   + (row.duration   or 0)
      keystrokes = keystrokes + (row.keystrokes or 0)
      words      = words      + (row.words      or 0)
    end
    vim.notify(
      string.format(
        "Today — Time: %s | Keystrokes: %s | Words: %s",
        util.format_time(duration),
        util.format_number(keystrokes),
        util.format_number(words)
      ),
      vim.log.levels.INFO
    )
  end, { desc = "Print today's stats to the command line" })

  vim.api.nvim_create_user_command("StatsFlush", function()
    session.flush()
    vim.notify("stats.nvim: session flushed", vim.log.levels.INFO)
  end, { desc = "Manually flush session state to the database" })
end

-- Public API
M.get_today     = function() return storage.get_today() end
M.get_project   = function(p) return storage.get_project(p) end
M.get_totals    = function() return storage.get_totals() end
M.get_last_n_days = function(n) return storage.get_last_n_days(n) end
M.flush         = function() session.flush() end

return M
