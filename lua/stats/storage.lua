local M = {}

local config = require("stats.config")
local db = nil

-- Single-line DDL strings avoid a sqlite.lua quirk with multi-line statements.
-- UNIQUE constraint is expressed as a UNIQUE INDEX (not inline in the table),
-- which is equivalent for ON CONFLICT and avoids another compatibility issue.
local CREATE_TABLE = "CREATE TABLE IF NOT EXISTS sessions (id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT NOT NULL, project TEXT NOT NULL, filepath TEXT NOT NULL, duration INTEGER NOT NULL DEFAULT 0, keystrokes INTEGER NOT NULL DEFAULT 0, words INTEGER NOT NULL DEFAULT 0)"
local CREATE_UNIQUE_IDX  = "CREATE UNIQUE INDEX IF NOT EXISTS idx_sessions_unique ON sessions(date, project, filepath)"
local CREATE_IDX_DATE    = "CREATE INDEX IF NOT EXISTS idx_sessions_date ON sessions(date)"
local CREATE_IDX_PROJECT = "CREATE INDEX IF NOT EXISTS idx_sessions_project ON sessions(project)"

local UPSERT_SQL = "INSERT INTO sessions (date, project, filepath, duration, keystrokes, words) VALUES (?, ?, ?, ?, ?, ?) ON CONFLICT(date, project, filepath) DO UPDATE SET duration=duration+excluded.duration, keystrokes=keystrokes+excluded.keystrokes, words=words+excluded.words"

function M.setup()
  local path = config.options.db_path
  local dir  = vim.fn.fnamemodify(path, ":h")
  vim.fn.mkdir(dir, "p")

  local sqlite
  local ok, err = pcall(function()
    sqlite = require("sqlite")
  end)
  if not ok then
    vim.notify(
      "stats.nvim: sqlite.lua not found — install kkharji/sqlite.lua\n" .. tostring(err),
      vim.log.levels.ERROR
    )
    return
  end

  ok, err = pcall(function()
    db = sqlite:open(path)
  end)
  if not ok or not db then
    vim.notify("stats.nvim: failed to open database: " .. tostring(err), vim.log.levels.ERROR)
    return
  end

  local stmts = { CREATE_TABLE, CREATE_UNIQUE_IDX, CREATE_IDX_DATE, CREATE_IDX_PROJECT }
  for _, sql in ipairs(stmts) do
    ok, err = pcall(function() db:eval(sql) end)
    if not ok then
      vim.notify("stats.nvim: schema migration failed: " .. tostring(err) .. "\nSQL: " .. sql, vim.log.levels.ERROR)
      return
    end
  end
end

function M.upsert(date, project, filepath, duration, keystrokes, words)
  if not db then return end
  local ok, err = pcall(function()
    db:eval(UPSERT_SQL, { date, project, filepath, duration, keystrokes, words })
  end)
  if not ok then
    vim.notify("stats.nvim: upsert failed: " .. tostring(err), vim.log.levels.ERROR)
  end
end

function M.get_today()
  if not db then return {} end
  local ok, result = pcall(function()
    return db:eval("SELECT * FROM sessions WHERE date = ?", { os.date("%Y-%m-%d") })
  end)
  if not ok then
    vim.notify("stats.nvim: get_today failed: " .. tostring(result), vim.log.levels.ERROR)
    return {}
  end
  return type(result) == "table" and result or {}
end

function M.get_project(project)
  if not db then return {} end
  local ok, result = pcall(function()
    return db:eval("SELECT * FROM sessions WHERE project = ?", { project })
  end)
  if not ok then
    vim.notify("stats.nvim: get_project failed: " .. tostring(result), vim.log.levels.ERROR)
    return {}
  end
  return type(result) == "table" and result or {}
end

function M.get_totals()
  if not db then return {} end
  local ok, result = pcall(function()
    return db:eval("SELECT COALESCE(SUM(duration),0) AS duration, COALESCE(SUM(keystrokes),0) AS keystrokes, COALESCE(SUM(words),0) AS words FROM sessions")
  end)
  if not ok then
    vim.notify("stats.nvim: get_totals failed: " .. tostring(result), vim.log.levels.ERROR)
    return {}
  end
  return type(result) == "table" and result or {}
end

function M.get_last_n_days(n)
  if not db then return {} end
  local cutoff = os.date("%Y-%m-%d", os.time() - (n - 1) * 86400)
  local ok, result = pcall(function()
    return db:eval(
      "SELECT * FROM sessions WHERE date >= ? ORDER BY date DESC",
      { cutoff }
    )
  end)
  if not ok then
    vim.notify("stats.nvim: get_last_n_days failed: " .. tostring(result), vim.log.levels.ERROR)
    return {}
  end
  return type(result) == "table" and result or {}
end

function M.close()
  if db then
    pcall(function() db:close() end)
    db = nil
  end
end

return M
