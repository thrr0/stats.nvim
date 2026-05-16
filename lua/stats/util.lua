local M = {}

function M.format_time(seconds)
  seconds = math.floor(seconds or 0)
  local h = math.floor(seconds / 3600)
  local m = math.floor((seconds % 3600) / 60)
  local s = seconds % 60
  if h > 0 then
    return string.format("%dh %02dm", h, m)
  elseif m > 0 then
    return string.format("%dm %02ds", m, s)
  else
    return string.format("%ds", s)
  end
end

function M.format_number(n)
  n = math.floor(n or 0)
  local s = tostring(n)
  return s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end

function M.word_count(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then return 0 end
  local bt = vim.api.nvim_buf_get_option(bufnr, "buftype")
  if bt ~= "" then return 0 end
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local text = table.concat(lines, " ")
  local count = 0
  for _ in text:gmatch("%S+") do
    count = count + 1
  end
  return count
end

function M.get_project(dir)
  if not dir or dir == "" then return vim.fn.getcwd() end
  local result = vim.fn.systemlist(
    "git -C " .. vim.fn.shellescape(dir) .. " rev-parse --show-toplevel 2>/dev/null"
  )
  if vim.v.shell_error == 0 and result[1] and result[1] ~= "" then
    return vim.fn.trim(result[1])
  end
  return vim.fn.getcwd()
end

function M.today()
  return os.date("%Y-%m-%d")
end

return M
