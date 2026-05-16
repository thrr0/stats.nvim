local config  = require("stats.config")
local storage = require("stats.storage")
local session = require("stats.session")
local util    = require("stats.util")

local TEST_DB = "/tmp/stats_nvim_session_test_" .. tostring(os.time()) .. ".db"

local function setup_all()
  config.setup({
    db_path           = TEST_DB,
    ignored_filetypes = {},
    ignored_buftypes  = { "nofile", "terminal", "prompt", "quickfix" },
    flush_interval    = 0,
  })
  storage.setup()
  -- Clear state between tests via flush_and_clear
  session.flush_and_clear()
end

local function teardown_all()
  storage.close()
  os.remove(TEST_DB)
end

local function make_tracked_buf(name)
  local bufnr = vim.api.nvim_create_buf(false, true)
  -- Give it a name so it looks like a real file
  vim.api.nvim_buf_set_name(bufnr, name)
  -- buftype "" means normal file buffer (tracked)
  vim.api.nvim_buf_set_option(bufnr, "buftype", "")
  return bufnr
end

describe("session.on_insert_char", function()
  before_each(setup_all)
  after_each(teardown_all)

  it("increments the keystroke counter", function()
    session.flush_and_clear()
    local state = session.get_state()
    assert.equal(0, state.keystrokes)
    session.on_insert_char()
    session.on_insert_char()
    session.on_insert_char()
    assert.equal(3, state.keystrokes)
  end)
end)

describe("session.on_buf_enter", function()
  before_each(setup_all)
  after_each(teardown_all)

  it("sets current_file and entry_time for tracked buffers", function()
    local bufnr = make_tracked_buf("/tmp/stats_test_enter.lua")
    session.on_buf_enter(bufnr)
    local state = session.get_state()
    assert.equal("/tmp/stats_test_enter.lua", state.current_file)
    assert.is_number(state.entry_time)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("clears state for nofile buftype", function()
    local bufnr = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_option(bufnr, "buftype", "nofile")
    session.on_buf_enter(bufnr)
    local state = session.get_state()
    assert.is_nil(state.current_file)
    assert.is_nil(state.entry_time)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("resets keystrokes on buffer entry", function()
    session.on_insert_char()
    session.on_insert_char()
    local bufnr = make_tracked_buf("/tmp/stats_test_enter2.lua")
    session.on_buf_enter(bufnr)
    local state = session.get_state()
    assert.equal(0, state.keystrokes)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)
end)

describe("session.on_buf_write", function()
  before_each(setup_all)
  after_each(teardown_all)

  it("records word count snapshot on first write", function()
    local bufnr = make_tracked_buf("/tmp/stats_test_write.lua")
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "hello world foo" })
    session.on_buf_write(bufnr)
    local state = session.get_state()
    assert.equal(3, state.word_snapshots["/tmp/stats_test_write.lua"])
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("computes positive word delta between writes", function()
    local bufnr = make_tracked_buf("/tmp/stats_test_write2.lua")
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "one two" })
    session.on_buf_write(bufnr)
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "one two three four" })
    session.on_buf_write(bufnr)
    -- word delta = 4 - 2 = 2; check storage got it
    local rows = storage.get_today()
    local total_words = 0
    for _, row in ipairs(rows) do
      total_words = total_words + (row.words or 0)
    end
    assert.truthy(total_words >= 2)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("ignores negative deltas (deletions)", function()
    local bufnr = make_tracked_buf("/tmp/stats_test_write3.lua")
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "one two three four" })
    session.on_buf_write(bufnr)
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "one" })
    session.on_buf_write(bufnr)
    local state = session.get_state()
    -- snapshot should now be 1
    assert.equal(1, state.word_snapshots["/tmp/stats_test_write3.lua"])
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)
end)

describe("session.flush", function()
  before_each(setup_all)
  after_each(teardown_all)

  it("writes accumulated duration and keystrokes to storage", function()
    local bufnr = make_tracked_buf("/tmp/stats_test_flush.lua")
    session.on_buf_enter(bufnr)
    session.on_insert_char()
    session.on_insert_char()
    session.flush()
    local rows = storage.get_today()
    assert.truthy(#rows >= 1)
    local found = false
    for _, row in ipairs(rows) do
      if row.filepath == "/tmp/stats_test_flush.lua" then
        found = true
        assert.truthy(row.keystrokes >= 2)
      end
    end
    assert.is_true(found)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("resets keystrokes and entry_time after flush", function()
    local bufnr = make_tracked_buf("/tmp/stats_test_flush2.lua")
    session.on_buf_enter(bufnr)
    session.on_insert_char()
    local before_flush = session.get_state().entry_time
    ;(vim.uv or vim.loop).sleep(1100)  -- ensure at least 1 second passes
    session.flush()
    local state = session.get_state()
    assert.equal(0, state.keystrokes)
    assert.truthy(state.entry_time > before_flush)
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)
end)
