local config = require("sf-log.config")

local M = {}

M.timer = nil
M.running = false
M.interval = nil -- resolved on first use
M.intervals = { 5, 15, 30, 60 }

--- Known log IDs to detect new logs
M._known_ids = {}

--- Start auto-fetching logs
function M.start()
  if M.running then return end

  M.interval = M.interval or config.values.auto_fetch_interval
  M.running = true

  -- Seed known IDs from current state
  local sflog = require("sf-log")
  for _, log in ipairs(sflog.state.log_entries) do
    M._known_ids[log.id] = true
  end

  M._create_timer()

  if config.values.notify then
    vim.notify(
      string.format("SF Log: Auto-fetch ON (every %ds)", M.interval),
      vim.log.levels.INFO
    )
  end
end

--- Stop auto-fetching
function M.stop()
  if not M.running then return end

  M.running = false
  if M.timer then
    M.timer:stop()
  end

  if config.values.notify then
    vim.notify("SF Log: Auto-fetch OFF", vim.log.levels.INFO)
  end
end

--- Toggle auto-fetch on/off
function M.toggle()
  if M.running then
    M.stop()
  else
    M.start()
  end
end

--- Set the auto-fetch interval
---@param seconds number
function M.set_interval(seconds)
  M.interval = seconds
  if config.values.notify then
    vim.notify(
      string.format("SF Log: Auto-fetch interval set to %ds", seconds),
      vim.log.levels.INFO
    )
  end

  -- Restart timer if running
  if M.running then
    if M.timer then M.timer:stop() end
    M._create_timer()
  end
end

--- Cycle through available intervals
function M.cycle_interval()
  M.interval = M.interval or config.values.auto_fetch_interval

  -- Find current index
  local current_idx = 1
  for i, v in ipairs(M.intervals) do
    if v == M.interval then
      current_idx = i
      break
    end
  end

  -- Cycle to next
  local next_idx = (current_idx % #M.intervals) + 1
  M.set_interval(M.intervals[next_idx])
end

--- Create/restart the libuv timer
function M._create_timer()
  if not M.timer then
    M.timer = vim.uv.new_timer()
  end

  local interval_ms = M.interval * 1000

  M.timer:start(interval_ms, interval_ms, vim.schedule_wrap(function()
    if not M.running then return end
    M._fetch()
  end))
end

--- Perform a fetch and check for new logs
function M._fetch()
  local sflog = require("sf-log")
  local org = sflog.state.current_org
  if not org then return end

  require("sf-log.sf.logs").fetch_list(org, function(logs)
    -- Find new logs
    local new_logs = {}
    for _, log in ipairs(logs) do
      if not M._known_ids[log.id] then
        table.insert(new_logs, log)
        M._known_ids[log.id] = true
      end
    end

    -- Update state
    sflog.state.log_entries = logs

    -- Re-render table if UI is open
    if sflog.state.is_open then
      require("sf-log.ui.log_table").render(logs)
    end

    -- Notify about new logs
    if #new_logs > 0 and config.values.notify then
      vim.notify(
        string.format("SF Log: %d new log(s) found", #new_logs),
        vim.log.levels.INFO
      )
    end
  end)
end

--- Cleanup (called on plugin unload or VimLeave)
function M.destroy()
  M.running = false
  if M.timer then
    M.timer:stop()
    M.timer:close()
    M.timer = nil
  end
  M._known_ids = {}
end

return M
