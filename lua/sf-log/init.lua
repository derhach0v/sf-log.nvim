local config = require("sf-log.config")

local M = {}

--- Plugin state
M.state = {
  current_org = nil,
  is_open = false,
  log_entries = {},
}

--- Setup the plugin
---@param opts table|nil
function M.setup(opts)
  config.setup(opts)

  -- Initialize integrations (sf.nvim, overseer.nvim)
  require("sf-log.integrations").setup()

  M._setup_keymaps()
  M._detect_org()

  if config.values.auto_fetch then
    vim.defer_fn(function()
      require("sf-log.autofetch").start()
    end, 1000)
  end
end

--- Detect the current default org from sf config.
--- Checks sf.nvim first (if available), then falls back to sf CLI.
function M._detect_org()
  if config.values.default_org then
    M.state.current_org = config.values.default_org
    return
  end

  -- Try sf.nvim first
  local integrations = require("sf-log.integrations")
  if integrations.sync_org() then
    local sf_org = integrations.sf().get_target_org()
    if sf_org then
      M.state.current_org = sf_org
      return
    end
  end

  -- Fall back to sf CLI config
  require("sf-log.sf.cli").run({ "config", "get", "target-org" }, function(ok, data)
    if ok and data and data.result and data.result[1] then
      M.state.current_org = data.result[1].value
    end
  end)
end

--- Set the current org.
--- Syncs to sf.nvim if available.
---@param org string
function M.set_org(org)
  M.state.current_org = org

  -- Sync to sf.nvim
  local integrations = require("sf-log.integrations")
  if integrations.sync_org() then
    integrations.sf().sync_org_to_sf_nvim(org)
  end

  if config.values.notify then
    vim.notify("SF Log: target org -> " .. org, vim.log.levels.INFO)
  end
end

--- Get current org or warn.
--- Checks sf.nvim for drift (user may have changed org via :SF command).
---@return string|nil
function M.get_org()
  -- Check if sf.nvim's org drifted from ours
  local integrations = require("sf-log.integrations")
  if integrations.sync_org() then
    local drifted = integrations.sf().check_org_drift(M.state.current_org)
    if drifted then
      M.state.current_org = drifted
    end
  end

  if not M.state.current_org then
    vim.notify("SF Log: No target org set. Use :SfOrg or SS to select one.", vim.log.levels.WARN)
    return nil
  end
  return M.state.current_org
end

--- Toggle the log viewer UI
function M.toggle()
  local layout = require("sf-log.ui.layout")
  if M.state.is_open then
    layout.close()
    M.state.is_open = false
  else
    layout.open()
    M.state.is_open = true
    M.refresh()
  end
end

--- Refresh the log list
function M.refresh()
  local org = M.get_org()
  if not org then return end

  local log_table = require("sf-log.ui.log_table")
  log_table.set_loading(true)

  require("sf-log.sf.logs").fetch_list(org, function(logs)
    M.state.log_entries = logs
    log_table.set_loading(false)
    if M.state.is_open then
      log_table.render(logs)
    end
  end)
end

--- Setup global keymaps
function M._setup_keymaps()
  local km = config.values.keymaps

  vim.keymap.set("n", km.toggle, function()
    M.toggle()
  end, { desc = "SF Log: Toggle viewer" })

  vim.keymap.set("n", km.org_select, function()
    require("sf-log.sf.orgs").pick()
  end, { desc = "SF Log: Select org" })

  vim.keymap.set("n", km.apex_buffer, function()
    require("sf-log.sf.apex").open_buffer()
  end, { desc = "SF Log: Open Apex buffer" })

  vim.keymap.set("v", km.apex_run_visual, function()
    require("sf-log.sf.apex").run_visual()
  end, { desc = "SF Log: Execute selected Apex" })

  vim.keymap.set("n", km.snippet_browse, function()
    require("sf-log.snippets").pick()
  end, { desc = "SF Log: Browse snippets" })

  vim.keymap.set({ "n", "v" }, km.snippet_save, function()
    require("sf-log.snippets").save()
  end, { desc = "SF Log: Save snippet" })

  vim.keymap.set("n", km.auto_fetch_toggle, function()
    require("sf-log.autofetch").toggle()
  end, { desc = "SF Log: Toggle auto-fetch" })

  vim.keymap.set("n", km.auto_fetch_interval, function()
    require("sf-log.autofetch").cycle_interval()
  end, { desc = "SF Log: Cycle auto-fetch interval" })
end

return M
