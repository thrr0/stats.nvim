local M = {}

local storage = require("stats.storage")
local util    = require("stats.util")

-- Total display dimensions (including hand-drawn box border)
local W = 39  -- window width
local H = 21  -- window height
local IW = 37 -- inner content width (W minus 2 border chars)

local function pad(s, width)
  return s .. string.rep(" ", math.max(0, width - #s))
end

local function box_top()    return "╭" .. string.rep("─", IW) .. "╮" end
local function box_bottom() return "╰" .. string.rep("─", IW) .. "╯" end
local function box_sep()    return "├" .. string.rep("─", IW) .. "┤" end
local function box_blank()  return "│" .. string.rep(" ", IW) .. "│" end

local function box_line(content)
  return "│" .. pad(content, IW) .. "│"
end

local function title_line()
  local t   = "stats.nvim"
  local lp  = math.floor((IW - #t) / 2)
  return box_line(string.rep(" ", lp) .. t)
end

local function section_line(title)
  return box_line("  " .. title)
end

local function sub_divider()
  -- 2 leading spaces + dashes + 2 trailing spaces = IW
  return box_line("  " .. string.rep("─", IW - 4) .. "  ")
end

local function stat_line(label, value)
  -- label column is padded to 11 chars; "  " prefix
  local content = string.format("  %-11s%s", label, value)
  return box_line(content)
end

local function project_section_line(project)
  local abbr = vim.fn.fnamemodify(project, ":~")
  local prefix = "  This Project"
  local suffix_open = "  ("
  local suffix_close = ")"
  -- available space for abbr: IW - #prefix - #suffix_open - #suffix_close - 2 trailing spaces
  local available = IW - #prefix - #suffix_open - #suffix_close - 2
  if #abbr > available then
    abbr = abbr:sub(1, available - 3) .. "..."
  end
  local content = prefix .. suffix_open .. abbr .. suffix_close
  return box_line(content)
end

local function aggregate(rows)
  if type(rows) ~= "table" then return 0, 0, 0 end
  local duration, keystrokes, words = 0, 0, 0
  for _, row in ipairs(rows) do
    duration   = duration   + (row.duration   or 0)
    keystrokes = keystrokes + (row.keystrokes or 0)
    words      = words      + (row.words      or 0)
  end
  return duration, keystrokes, words
end

local function build_lines(project)
  local today_rows   = storage.get_today()
  local project_rows = storage.get_project(project)
  local total_rows   = storage.get_totals()
  local total        = (total_rows and total_rows[1]) or {}

  local td, tk, tw = aggregate(today_rows)
  local pd, pk, pw = aggregate(project_rows)
  local ad = total.duration   or 0
  local ak = total.keystrokes or 0
  local aw = total.words      or 0

  return {
    box_top(),
    title_line(),
    box_sep(),
    section_line("Today"),
    sub_divider(),
    stat_line("Time",        util.format_time(td)),
    stat_line("Keystrokes",  util.format_number(tk)),
    stat_line("Words",       util.format_number(tw)),
    box_blank(),
    project_section_line(project),
    sub_divider(),
    stat_line("Time",        util.format_time(pd)),
    stat_line("Keystrokes",  util.format_number(pk)),
    stat_line("Words",       util.format_number(pw)),
    box_blank(),
    section_line("All Time"),
    sub_divider(),
    stat_line("Time",        util.format_time(ad)),
    stat_line("Keystrokes",  util.format_number(ak)),
    stat_line("Words",       util.format_number(aw)),
    box_bottom(),
  }
end

function M.show()
  local project = util.get_project(vim.fn.getcwd())
  local lines   = build_lines(project)

  local uis      = vim.api.nvim_list_uis()
  local screen_w = uis[1] and uis[1].width  or 80
  local screen_h = uis[1] and uis[1].height or 24
  local row      = math.max(0, math.floor((screen_h - H) / 2))
  local col      = math.max(0, math.floor((screen_w - W) / 2))

  local bufnr = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_option(bufnr, "buftype",   "nofile")
  vim.api.nvim_buf_set_option(bufnr, "bufhidden", "wipe")
  vim.api.nvim_buf_set_option(bufnr, "modifiable", true)
  vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
  vim.api.nvim_buf_set_option(bufnr, "modifiable", false)

  local winnr = vim.api.nvim_open_win(bufnr, true, {
    relative  = "editor",
    row       = row,
    col       = col,
    width     = W,
    height    = H,
    style     = "minimal",
    border    = "none",
    focusable = true,
    zindex    = 50,
  })

  vim.api.nvim_win_set_option(winnr, "wrap",   false)
  vim.api.nvim_win_set_option(winnr, "cursorline", false)

  local close = function()
    if vim.api.nvim_win_is_valid(winnr) then
      vim.api.nvim_win_close(winnr, true)
    end
  end

  local opts = { buffer = bufnr, nowait = true, silent = true }
  vim.keymap.set("n", "q",     close, opts)
  vim.keymap.set("n", "<Esc>", close, opts)
end

return M
