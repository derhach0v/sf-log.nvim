local cli = require("sf-log.sf.cli")

local M = {}

--- Fetch list of debug logs from the org
---@param org string org alias or username
---@param callback fun(logs: table[])
function M.fetch_list(org, callback)
  cli.run({ "apex", "list", "log", "-o", org }, function(ok, data)
    if not ok then
      vim.notify("SF Log: Failed to fetch log list: " .. tostring(data), vim.log.levels.ERROR)
      callback({})
      return
    end

    local logs = {}
    local result = data.result or {}

    for _, entry in ipairs(result) do
      table.insert(logs, {
        id = entry.Id or "",
        application = entry.Application or "",
        duration_ms = entry.DurationMilliseconds or 0,
        location = entry.Location or "",
        log_length = entry.LogLength or 0,
        log_user = entry.LogUser and entry.LogUser.Name or "",
        operation = entry.Operation or "",
        request = entry.Request or "",
        start_time = entry.StartTime or "",
        status = entry.Status or "",
      })
    end

    callback(logs)
  end)
end

--- Fetch a single log's content by ID
---@param org string org alias or username
---@param log_id string the ApexLog Id
---@param callback fun(ok: boolean, content: string)
function M.fetch_log(org, log_id, callback)
  cli.run_raw({ "apex", "get", "log", "--log-id", log_id, "-o", org }, function(ok, data)
    if not ok then
      vim.notify("SF Log: Failed to fetch log " .. log_id .. ": " .. tostring(data), vim.log.levels.ERROR)
    end
    callback(ok, data or "")
  end)
end

return M
