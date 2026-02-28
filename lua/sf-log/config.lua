local M = {}

M.defaults = {
  -- Target org alias/username. nil = auto-detect from sf config
  default_org = nil,

  -- Auto-fetch settings
  auto_fetch = false,
  auto_fetch_interval = 30, -- seconds (5, 15, 30, 60)

  -- How many logs to list
  log_limit = 50,

  -- Snippet storage
  snippet_dir = vim.fn.expand("~/.config/sf-log-nvim/snippets"),

  -- Keymaps (global)
  keymaps = {
    toggle = "<leader>sf",          -- Toggle log viewer UI
    org_select = "SS",              -- Org selector (fzf-lua)
    apex_buffer = "<leader>sa",     -- Open Apex execution buffer
    apex_run_visual = "<leader>se", -- Execute selected Apex
    snippet_browse = "<leader>sn",  -- Open snippet picker
    snippet_save = "<leader>sN",    -- Save as snippet
    auto_fetch_toggle = "<leader>st",    -- Toggle auto-fetch
    auto_fetch_interval = "<leader>si",  -- Cycle interval
  },

  -- Keymaps local to the log table buffer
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

  -- Notifications
  notify = true,

  -- Integrations (both are optional, auto-detected)
  integrations = {
    sf_nvim = {
      enabled = true,       -- auto-detect sf.nvim if available
      sync_org = true,      -- bidirectional org state sync
      use_for_apex = true,  -- delegate apex execution to sf.nvim terminal
    },
    overseer = {
      enabled = true,       -- auto-detect overseer.nvim if available
      apex_execution = true, -- run apex as overseer task
      log_fetching = true,   -- download logs as overseer task
    },
  },
}

--- Resolved config (populated after setup)
M.values = {}

--- Merge user config with defaults
---@param opts table|nil
function M.setup(opts)
  M.values = vim.tbl_deep_extend("force", {}, M.defaults, opts or {})
end

return M
