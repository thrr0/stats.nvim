local M = {}

local config  = require("stats.config")
local session = require("stats.session")

local uv    = vim.uv or vim.loop
local timer = nil

local function setup_timer()
  local interval = config.options.flush_interval
  if not interval or interval <= 0 then return end
  timer = uv.new_timer()
  timer:start(interval * 1000, interval * 1000, vim.schedule_wrap(function()
    session.flush()
  end))
end

function M.setup()
  local aug = vim.api.nvim_create_augroup("stats_nvim", { clear = true })

  vim.api.nvim_create_autocmd("BufEnter", {
    group    = aug,
    callback = function(ev)
      session.on_buf_enter(ev.buf)
    end,
  })

  vim.api.nvim_create_autocmd("BufLeave", {
    group    = aug,
    callback = function(ev)
      session.on_buf_leave(ev.buf)
    end,
  })

  vim.api.nvim_create_autocmd("InsertCharPre", {
    group    = aug,
    callback = function()
      session.on_insert_char()
    end,
  })

  vim.api.nvim_create_autocmd("BufWritePost", {
    group    = aug,
    callback = function(ev)
      session.on_buf_write(ev.buf)
    end,
  })

  vim.api.nvim_create_autocmd("VimLeavePre", {
    group    = aug,
    callback = function()
      if timer then
        timer:stop()
        timer:close()
        timer = nil
      end
      session.flush_and_clear()
    end,
  })

  setup_timer()
end

return M
