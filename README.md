# sf-log.nvim

A Neovim plugin for viewing Salesforce debug logs, executing anonymous Apex, and managing code snippets. Integrates optionally with [sf.nvim](https://github.com/xixiaofinland/sf.nvim) and [overseer.nvim](https://github.com/stevearc/overseer.nvim).

## Features

- **Log Viewer** — Persistent table of debug logs (same columns as SF Developer Console) with syntax-highlighted log viewer above
- **Org Selector** — Fuzzy-pick authenticated orgs via fzf-lua, set as target
- **Anonymous Apex** — Dedicated scratch buffer and visual-selection execution with parsed result display
- **Snippets** — Save, browse, and load Apex snippets from `~/.config/sf-log-nvim/snippets/`
- **Auto-fetch** — Poll for new logs on a configurable interval (5/15/30/60s)
- **sf.nvim integration** — Bidirectional org sync, delegate Apex execution to sf.nvim's terminal
- **overseer.nvim integration** — Apex runs and log downloads as tracked overseer tasks

## Requirements

- Neovim >= 0.10
- [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli) (`sf` v2+)
- [fzf-lua](https://github.com/ibhagwan/fzf-lua)

Optional:
- [sf.nvim](https://github.com/xixiaofinland/sf.nvim) — org sync + Apex terminal
- [overseer.nvim](https://github.com/stevearc/overseer.nvim) — task tracking

## Installation

### lazy.nvim

```lua
{
  "denysderhachov/sf-log.nvim",
  dependencies = {
    "ibhagwan/fzf-lua",
    -- optional:
    -- "xixiaofinland/sf.nvim",
    -- "stevearc/overseer.nvim",
  },
  config = function()
    require("sf-log").setup()
  end,
}
```

### lazy.nvim (full config example)

```lua
{
  "denysderhachov/sf-log.nvim",
  dependencies = {
    "ibhagwan/fzf-lua",
    "xixiaofinland/sf.nvim",
    "stevearc/overseer.nvim",
  },
  keys = {
    { "<leader>sf", desc = "SF Log: Toggle viewer" },
    { "SS",         desc = "SF Log: Select org" },
    { "<leader>sa", desc = "SF Log: Open Apex buffer" },
    { "<leader>se", mode = "v", desc = "SF Log: Execute selected Apex" },
    { "<leader>sn", desc = "SF Log: Browse snippets" },
  },
  config = function()
    require("sf-log").setup({
      auto_fetch = false,
      auto_fetch_interval = 30,
      log_limit = 50,
      snippet_dir = vim.fn.expand("~/.config/sf-log-nvim/snippets"),
      layout = {
        table_height = 15,
      },
      integrations = {
        sf_nvim = {
          enabled = true,
          sync_org = true,
          use_for_apex = true,
        },
        overseer = {
          enabled = true,
          apex_execution = true,
          log_fetching = true,
        },
      },
    })
  end,
}
```

## Usage

### Commands

| Command | Description |
|---|---|
| `:SfLog` | Toggle the log viewer (table + viewer split) |
| `:SfLogRefresh` | Refresh the log list |
| `:SfOrg` | Open org selector (fzf-lua) |
| `:SfApex` | Open anonymous Apex scratch buffer |
| `:SfApexRun` | Execute the current Apex buffer |
| `:SfSnippets` | Browse saved Apex snippets |
| `:SfSnippetSave [name]` | Save current buffer/selection as snippet |
| `:SfAutoFetch [on\|off\|toggle]` | Control auto-fetch |
| `:SfAutoFetchInterval [5\|15\|30\|60]` | Set auto-fetch interval |

### Keybindings

| Key | Mode | Context | Action |
|---|---|---|---|
| `<leader>sf` | n | Global | Toggle log viewer |
| `SS` | n | Global | Select org |
| `<Enter>` | n | Log table | Fetch and open selected log |
| `r` | n | Log table | Refresh log list |
| `q` | n | Log table | Collapse/expand table |
| `<leader>sa` | n | Global | Open Apex scratch buffer |
| `<leader>sr` | n | Apex buffer | Execute current Apex buffer |
| `<leader>se` | v | Global | Execute selected text as Apex |
| `<leader>sn` | n | Global | Browse snippets |
| `<leader>sN` | n/v | Global | Save buffer/selection as snippet |
| `<leader>st` | n | Global | Toggle auto-fetch |
| `<leader>si` | n | Global | Cycle auto-fetch interval |

All keybindings are configurable via `setup()`.

### Log Table Columns

Matches the Salesforce Developer Console:

| Column | Description |
|---|---|
| Timestamp | Log start time |
| Status | Success/Error |
| Duration | Execution time (ms) |
| Size | Log file size |
| Operation | Apex operation |
| Request | Request type |
| Application | Source application |
| Location | Server location |
| User | Log user name |

## Integration Behavior

The plugin auto-detects sf.nvim and overseer.nvim at setup time:

| sf.nvim | overseer | Apex execution | Log download | Org state |
|---|---|---|---|---|
| No | No | jobstart + float result | jobstart | standalone |
| Yes | No | sf.nvim terminal | jobstart | bidirectional sync |
| No | Yes | overseer task + float result | overseer task | standalone |
| Yes | Yes | sf.nvim terminal (uses overseer internally) | overseer task | bidirectional sync |

Disable any integration explicitly:

```lua
require("sf-log").setup({
  integrations = {
    sf_nvim = { enabled = false },
    overseer = { enabled = false },
  },
})
```

## Configuration

```lua
require("sf-log").setup({
  -- Target org alias/username. nil = auto-detect from sf config or sf.nvim
  default_org = nil,

  -- Auto-fetch
  auto_fetch = false,
  auto_fetch_interval = 30, -- seconds

  -- How many logs to list
  log_limit = 50,

  -- Snippet storage
  snippet_dir = vim.fn.expand("~/.config/sf-log-nvim/snippets"),

  -- Notifications
  notify = true,

  -- Keymaps (set to false to disable a keymap)
  keymaps = {
    toggle = "<leader>sf",
    org_select = "SS",
    apex_buffer = "<leader>sa",
    apex_run_visual = "<leader>se",
    snippet_browse = "<leader>sn",
    snippet_save = "<leader>sN",
    auto_fetch_toggle = "<leader>st",
    auto_fetch_interval = "<leader>si",
  },

  -- Log table buffer keymaps
  table_keymaps = {
    fetch_log = "<CR>",
    refresh = "r",
    collapse = "q",
  },

  -- Layout
  layout = {
    table_height = 15,
    table_position = "bottom",
  },

  -- Integrations
  integrations = {
    sf_nvim = {
      enabled = true,       -- auto-detect
      sync_org = true,      -- bidirectional org sync
      use_for_apex = true,  -- delegate apex to sf.nvim terminal
    },
    overseer = {
      enabled = true,       -- auto-detect
      apex_execution = true, -- apex as overseer task
      log_fetching = true,   -- log download as overseer task
    },
  },
})
```

## License

MIT
