local M = {}

local config  = require("stats.config")
local storage = require("stats.storage")
local util    = require("stats.util")

local state = {
  current_file   = nil,
  entry_time     = nil,
  keystrokes     = 0,
  word_snapshots = {},
}

local function is_tracked(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then return false end
  local ft = vim.api.nvim_buf_get_option(bufnr, "filetype")
  local bt = vim.api.nvim_buf_get_option(bufnr, "buftype")
  for _, v in ipairs(config.options.ignored_filetypes or {}) do
    if ft == v then return false end
  end
  for _, v in ipairs(config.options.ignored_buftypes or {}) do
    if bt == v then return false end
  end
  return true
end

function M.on_buf_enter(bufnr)
  if not is_tracked(bufnr) then return end
  local path = vim.api.nvim_buf_get_name(bufnr)
  if path == "" then return end
  state.current_file = path
  state.entry_time   = os.time()
  state.keystrokes   = 0
end

function M.on_buf_leave(bufnr)
  if not state.current_file or not state.entry_time then return end
  local path = vim.api.nvim_buf_is_valid(bufnr) and vim.api.nvim_buf_get_name(bufnr) or ""
  if path ~= state.current_file then return end

  local duration = os.time() - state.entry_time
  local project  = util.get_project(vim.fn.fnamemodify(path, ":h"))
  storage.upsert(util.today(), project, path, duration, state.keystrokes, 0)

  state.current_file = nil
  state.entry_time   = nil
  state.keystrokes   = 0
end

function M.on_insert_char()
  state.keystrokes = state.keystrokes + 1
end

function M.on_buf_write(bufnr)
  if not is_tracked(bufnr) then return end
  local path = vim.api.nvim_buf_get_name(bufnr)
  if path == "" then return end

  local count = util.word_count(bufnr)
  local prev  = state.word_snapshots[path] or 0
  local delta = math.max(0, count - prev)
  state.word_snapshots[path] = count

  if delta > 0 then
    local project = util.get_project(vim.fn.fnamemodify(path, ":h"))
    storage.upsert(util.today(), project, path, 0, 0, delta)
  end
end

-- Flush accumulated time and keystrokes; reset timer to now so the next
-- flush or BufLeave doesn't double-count elapsed seconds.
function M.flush()
  if not state.current_file or not state.entry_time then return end
  local path     = state.current_file
  local now      = os.time()
  local duration = now - state.entry_time
  if duration > 0 or state.keystrokes > 0 then
    local project = util.get_project(vim.fn.fnamemodify(path, ":h"))
    storage.upsert(util.today(), project, path, duration, state.keystrokes, 0)
  end
  state.entry_time = now
  state.keystrokes = 0
end

-- Flush and fully clear state (used on VimLeavePre).
function M.flush_and_clear()
  if state.current_file and state.entry_time then
    local path     = state.current_file
    local duration = os.time() - state.entry_time
    local project  = util.get_project(vim.fn.fnamemodify(path, ":h"))
    storage.upsert(util.today(), project, path, duration, state.keystrokes, 0)
  end
  state.current_file   = nil
  state.entry_time     = nil
  state.keystrokes     = 0
  state.word_snapshots = {}
end

function M.get_state()
  return state
end

return M
