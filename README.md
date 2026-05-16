# stats.nvim

A Neovim plugin that tracks your coding activity and displays stats in a floating dashboard.

**Tracked metrics:** time per file/project, keystrokes, and words written.

---

## Requirements

- Neovim >= 0.9
- [kkharji/sqlite.lua](https://github.com/kkharji/sqlite.lua)

---

## Installation

### lazy.nvim

```lua
{
  "thrr0/stats.nvim",
  dependencies = { "kkharji/sqlite.lua" },
  config = function()
    require("stats").setup()
  end,
}
```

### packer.nvim

```lua
use {
  "thrr0/stats.nvim",
  requires = { "kkharji/sqlite.lua" },
  config = function()
    require("stats").setup()
  end,
}
```

---

## Configuration

Call `setup()` with an optional config table. All fields are optional; the shown values are the defaults.

```lua
require("stats").setup({
  -- Path to the SQLite database file
  db_path = vim.fn.stdpath("data") .. "/stats.nvim/stats.db",

  -- Filetypes to ignore (no tracking)
  ignored_filetypes = {
    "NvimTree", "TelescopePrompt", "lazy", "mason", "help", "dashboard",
  },

  -- Buffer types to ignore (no tracking)
  ignored_buftypes = { "nofile", "terminal", "prompt", "quickfix" },

  -- Seconds between automatic flushes of in-memory state to the DB.
  -- Set to 0 to disable the timer and only flush on BufLeave / VimLeavePre.
  flush_interval = 30,
})
```

---

## Commands

| Command | Description |
|---|---|
| `:StatsShow` | Open the floating stats dashboard |
| `:StatsToday` | Print today's summary to the command line |
| `:StatsFlush` | Manually flush the current session to the database |

---

## Dashboard

`:StatsShow` opens a floating window centered on the editor:

```
╭─────────────────────────────────────╮
│           stats.nvim                │
├─────────────────────────────────────┤
│  Today                              │
│  ─────────────────────────────────  │
│  Time       2h 14m                  │
│  Keystrokes 3,842                   │
│  Words      1,204                   │
│                                     │
│  This Project  (~/code/stats.nvim)  │
│  ─────────────────────────────────  │
│  Time       5h 32m                  │
│  Keystrokes 9,210                   │
│  Words      2,890                   │
│                                     │
│  All Time                           │
│  ─────────────────────────────────  │
│  Time       48h 03m                 │
│  Keystrokes 124,300                 │
│  Words      38,102                  │
╰─────────────────────────────────────╯
```

Press `q` or `<Esc>` to close.

---

## Lua API

```lua
local stats = require("stats")

stats.get_today()          -- rows for today
stats.get_project(path)    -- all rows for a project path
stats.get_totals()         -- aggregated totals across all time
stats.get_last_n_days(n)   -- rows for the last n days
stats.flush()              -- flush current session to DB
```

---

## Running tests

Tests use [plenary.nvim](https://github.com/nvim-lua/plenary.nvim)'s `busted` runner.

```bash
make test
```

Edit `tests/minimal_init.lua` if plenary or sqlite.lua are installed in a non-standard location.

---

## How it works

- **Time**: seconds spent with the cursor in a buffer, measured between `BufEnter` and `BufLeave`.
- **Keystrokes**: count of `InsertCharPre` events.
- **Words**: positive word-count delta computed on each `BufWritePost` (words added, not deleted).
- **Project**: determined by `git rev-parse --show-toplevel`, falling back to `cwd`.
- **Storage**: one row per `(date, project, filepath)` triplet in SQLite; repeated flushes accumulate via `ON CONFLICT DO UPDATE`.
