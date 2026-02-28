--- overseer.nvim integration
--- Creates overseer tasks for SF CLI operations.
local M = {}

function M.setup()
  M.register_templates()
end

--- Check if overseer is actually loaded
---@return boolean
function M.is_available()
  local ok, _ = pcall(require, "overseer")
  return ok
end

--- Register SF Log task templates with overseer
function M.register_templates()
  local ok, overseer = pcall(require, "overseer")
  if not ok then return end

  -- Register the template provider for all sf-log tasks
  overseer.register_template({
    name = "SF: Execute Anonymous Apex",
    desc = "Run anonymous Apex code via Salesforce CLI",
    params = {
      file = { type = "string", desc = "Path to .apex file" },
      org = { type = "string", desc = "Target org alias or username" },
    },
    builder = function(params)
      return {
        cmd = { "sf", "apex", "run", "--file", params.file, "-o", params.org, "--json" },
        name = "SF: Execute Apex",
        components = {
          "sf_log_parse_result",
          { "on_complete_notify", statuses = { "FAILURE" } },
          "default",
        },
      }
    end,
  })

  overseer.register_template({
    name = "SF: Fetch Debug Log",
    desc = "Download a Salesforce debug log by ID",
    params = {
      log_id = { type = "string", desc = "ApexLog record ID" },
      org = { type = "string", desc = "Target org alias or username" },
    },
    builder = function(params)
      return {
        cmd = { "sf", "apex", "get", "log", "--log-id", params.log_id, "-o", params.org },
        name = "SF: Fetch Log " .. params.log_id:sub(1, 10),
        components = { "default" },
      }
    end,
  })
end

--- Execute anonymous Apex as an overseer task.
--- Creates a task, subscribes to completion, and calls back with parsed result.
---@param tmpfile string path to temp .apex file
---@param org string target org
---@param callback fun(ok: boolean, result: table)
function M.execute_apex(tmpfile, org, callback)
  local ok, overseer = pcall(require, "overseer")
  if not ok then
    callback(false, { error = "overseer.nvim not available" })
    return
  end

  local task = overseer.new_task({
    cmd = { "sf", "apex", "run", "--file", tmpfile, "-o", org, "--json" },
    name = "SF: Execute Apex",
    components = {
      "sf_log_parse_result",
      "default",
    },
  })

  task:subscribe("on_complete", function(_, status, result)
    vim.schedule(function()
      -- Clean up temp file
      os.remove(tmpfile)

      local sf_data = result and result.sf_data
      if status == "SUCCESS" and sf_data then
        callback(sf_data.success ~= false, sf_data)
      else
        callback(false, sf_data or { error = "Task failed with status: " .. tostring(status) })
      end
    end)
  end)

  task:start()
  return task
end

--- Fetch a debug log as an overseer task.
--- Captures raw stdout (not JSON) and calls back with the log content.
---@param log_id string
---@param org string
---@param callback fun(ok: boolean, content: string)
function M.fetch_log(log_id, org, callback)
  local ok, overseer = pcall(require, "overseer")
  if not ok then
    callback(false, "overseer.nvim not available")
    return
  end

  local output_lines = {}

  local task = overseer.new_task({
    cmd = { "sf", "apex", "get", "log", "--log-id", log_id, "-o", org },
    name = "SF: Fetch Log " .. log_id:sub(1, 10),
    components = { "default" },
  })

  task:subscribe("on_output_lines", function(_, lines)
    for _, line in ipairs(lines) do
      table.insert(output_lines, line)
    end
  end)

  task:subscribe("on_complete", function(_, status)
    vim.schedule(function()
      local content = table.concat(output_lines, "\n")
      callback(status == "SUCCESS", content)
    end)
  end)

  task:start()
  return task
end

return M
