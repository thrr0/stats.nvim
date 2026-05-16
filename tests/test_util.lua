local util = require("stats.util")

describe("util.format_time", function()
  it("formats zero seconds", function()
    assert.equal("0s", util.format_time(0))
  end)

  it("formats seconds only", function()
    assert.equal("45s", util.format_time(45))
  end)

  it("formats minutes and seconds", function()
    assert.equal("1m 30s", util.format_time(90))
  end)

  it("formats zero minutes with padding", function()
    assert.equal("1m 05s", util.format_time(65))
  end)

  it("formats hours and minutes", function()
    assert.equal("1h 00m", util.format_time(3600))
  end)

  it("formats hours and minutes with padding", function()
    assert.equal("1h 02m", util.format_time(3725))
  end)

  it("formats large values", function()
    assert.equal("48h 03m", util.format_time(48 * 3600 + 3 * 60 + 15))
  end)

  it("floors fractional input", function()
    assert.equal("2s", util.format_time(2.9))
  end)
end)

describe("util.format_number", function()
  it("formats zero", function()
    assert.equal("0", util.format_number(0))
  end)

  it("formats small numbers without commas", function()
    assert.equal("999", util.format_number(999))
  end)

  it("formats thousands", function()
    assert.equal("1,000", util.format_number(1000))
  end)

  it("formats large numbers", function()
    assert.equal("1,234,567", util.format_number(1234567))
  end)

  it("floors fractional input", function()
    assert.equal("3,842", util.format_number(3842.9))
  end)
end)

describe("util.word_count", function()
  it("counts words in a valid buffer", function()
    local bufnr = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "hello world", "foo bar baz" })
    assert.equal(5, util.word_count(bufnr))
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("returns 0 for empty buffer", function()
    local bufnr = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "" })
    assert.equal(0, util.word_count(bufnr))
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)

  it("returns 0 for invalid buffer", function()
    assert.equal(0, util.word_count(999999))
  end)

  it("returns 0 for nofile buftype", function()
    local bufnr = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_option(bufnr, "buftype", "nofile")
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "hello world" })
    assert.equal(0, util.word_count(bufnr))
    vim.api.nvim_buf_delete(bufnr, { force = true })
  end)
end)

describe("util.today", function()
  it("returns a date string in YYYY-MM-DD format", function()
    local today = util.today()
    assert.is_string(today)
    assert.truthy(today:match("^%d%d%d%d%-%d%d%-%d%d$"))
  end)
end)
