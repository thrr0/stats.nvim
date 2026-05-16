local config  = require("stats.config")
local storage = require("stats.storage")

local TEST_DB = "/tmp/stats_nvim_test_" .. tostring(os.time()) .. ".db"

local function setup_storage()
  config.setup({ db_path = TEST_DB })
  storage.setup()
end

local function teardown_storage()
  storage.close()
  os.remove(TEST_DB)
end

describe("storage.upsert and get_today", function()
  before_each(setup_storage)
  after_each(teardown_storage)

  it("inserts a new row", function()
    local today = os.date("%Y-%m-%d")
    storage.upsert(today, "/proj", "/proj/a.lua", 60, 100, 10)
    local rows = storage.get_today()
    assert.equal(1, #rows)
    local row = rows[1]
    assert.equal(60,  row.duration)
    assert.equal(100, row.keystrokes)
    assert.equal(10,  row.words)
  end)

  it("accumulates deltas on conflict", function()
    local today = os.date("%Y-%m-%d")
    storage.upsert(today, "/proj", "/proj/a.lua", 60, 100, 10)
    storage.upsert(today, "/proj", "/proj/a.lua", 30, 50,  5)
    local rows = storage.get_today()
    assert.equal(1, #rows)
    local row = rows[1]
    assert.equal(90,  row.duration)
    assert.equal(150, row.keystrokes)
    assert.equal(15,  row.words)
  end)

  it("keeps separate rows for different filepaths", function()
    local today = os.date("%Y-%m-%d")
    storage.upsert(today, "/proj", "/proj/a.lua", 60, 100, 10)
    storage.upsert(today, "/proj", "/proj/b.lua", 30, 50,  5)
    local rows = storage.get_today()
    assert.equal(2, #rows)
  end)

  it("returns empty table when no rows for today", function()
    local rows = storage.get_today()
    assert.equal(0, #rows)
  end)
end)

describe("storage.get_project", function()
  before_each(setup_storage)
  after_each(teardown_storage)

  it("returns only rows for the given project", function()
    local today = os.date("%Y-%m-%d")
    storage.upsert(today, "/proj_a", "/proj_a/a.lua", 60, 100, 10)
    storage.upsert(today, "/proj_b", "/proj_b/b.lua", 30, 50,  5)
    local rows = storage.get_project("/proj_a")
    assert.equal(1, #rows)
    assert.equal("/proj_a", rows[1].project)
  end)
end)

describe("storage.get_totals", function()
  before_each(setup_storage)
  after_each(teardown_storage)

  it("returns zeros when database is empty", function()
    local rows = storage.get_totals()
    local row  = rows and rows[1] or {}
    assert.equal(0, row.duration   or 0)
    assert.equal(0, row.keystrokes or 0)
    assert.equal(0, row.words      or 0)
  end)

  it("aggregates all rows", function()
    local today = os.date("%Y-%m-%d")
    storage.upsert(today, "/proj", "/proj/a.lua", 60,  100, 10)
    storage.upsert(today, "/proj", "/proj/b.lua", 120, 200, 20)
    local rows = storage.get_totals()
    local row  = rows and rows[1] or {}
    assert.equal(180, row.duration)
    assert.equal(300, row.keystrokes)
    assert.equal(30,  row.words)
  end)
end)

describe("storage.get_last_n_days", function()
  before_each(setup_storage)
  after_each(teardown_storage)

  it("returns rows within the last n days", function()
    local today = os.date("%Y-%m-%d")
    storage.upsert(today, "/proj", "/proj/a.lua", 60, 100, 10)
    local rows = storage.get_last_n_days(7)
    assert.equal(1, #rows)
  end)

  it("excludes rows older than n days", function()
    -- Insert a row for 30 days ago
    local old_date = os.date("%Y-%m-%d", os.time() - 30 * 86400)
    storage.upsert(old_date, "/proj", "/proj/a.lua", 60, 100, 10)
    local rows = storage.get_last_n_days(7)
    assert.equal(0, #rows)
  end)
end)
