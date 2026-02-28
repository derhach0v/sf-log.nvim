local M = {}

--- Run an sf CLI command asynchronously with JSON output
--- Appends --json automatically. Parses stdout as JSON.
---@param args string[] sf subcommand args (e.g. {"apex", "list", "log", "-o", "myorg"})
---@param callback fun(ok: boolean, data: table|string|nil)
---@return number job_id
function M.run(args, callback)
  local cmd = vim.list_extend({ "sf" }, args)
  table.insert(cmd, "--json")

  local stdout_chunks = {}
  local stderr_chunks = {}

  local job_id = vim.fn.jobstart(cmd, {
    stdout_buffered = true,
    stderr_buffered = true,
    on_stdout = function(_, data)
      if data then
        for _, line in ipairs(data) do
          if line ~= "" then
            table.insert(stdout_chunks, line)
          end
        end
      end
    end,
    on_stderr = function(_, data)
      if data then
        for _, line in ipairs(data) do
          if line ~= "" then
            table.insert(stderr_chunks, line)
          end
        end
      end
    end,
    on_exit = function(_, exit_code)
      vim.schedule(function()
        local raw = table.concat(stdout_chunks, "\n")
        if raw == "" and #stderr_chunks > 0 then
          callback(false, table.concat(stderr_chunks, "\n"))
          return
        end

        local ok, parsed = pcall(vim.json.decode, raw)
        if not ok then
          callback(false, "Failed to parse JSON: " .. raw:sub(1, 200))
          return
        end

        -- sf cli returns status field: 0 = success
        if parsed.status and parsed.status ~= 0 then
          local msg = parsed.message or parsed.name or "Unknown error"
          callback(false, msg)
          return
        end

        callback(true, parsed)
      end)
    end,
  })

  if job_id <= 0 then
    vim.schedule(function()
      callback(false, "Failed to start sf CLI. Is it installed?")
    end)
  end

  return job_id
end

--- Run an sf CLI command without --json, returning raw stdout
---@param args string[] sf subcommand args
---@param callback fun(ok: boolean, data: string)
---@return number job_id
function M.run_raw(args, callback)
  local cmd = vim.list_extend({ "sf" }, args)
  local stdout_chunks = {}
  local stderr_chunks = {}

  local job_id = vim.fn.jobstart(cmd, {
    stdout_buffered = true,
    stderr_buffered = true,
    on_stdout = function(_, data)
      if data then
        for _, line in ipairs(data) do
          table.insert(stdout_chunks, line)
        end
      end
    end,
    on_stderr = function(_, data)
      if data then
        for _, line in ipairs(data) do
          if line ~= "" then
            table.insert(stderr_chunks, line)
          end
        end
      end
    end,
    on_exit = function(_, exit_code)
      vim.schedule(function()
        local raw = table.concat(stdout_chunks, "\n")
        if exit_code ~= 0 and raw == "" then
          callback(false, table.concat(stderr_chunks, "\n"))
        else
          callback(true, raw)
        end
      end)
    end,
  })

  if job_id <= 0 then
    vim.schedule(function()
      callback(false, "Failed to start sf CLI. Is it installed?")
    end)
  end

  return job_id
end

--- Cancel a running job
---@param job_id number
function M.cancel(job_id)
  if job_id and job_id > 0 then
    pcall(vim.fn.jobstop, job_id)
  end
end

--- Run an sf CLI command as an overseer task (if overseer is available).
--- Falls back to M.run() if overseer is not present.
---@param args string[] sf subcommand args
---@param opts table { name: string, json: boolean, callback: fun(ok, data) }
---@return any task_or_job_id
function M.run_as_task(args, opts)
  opts = opts or {}
  local integrations = require("sf-log.integrations")

  if not integrations.has_overseer then
    -- Fall back to jobstart
    if opts.json == false then
      return M.run_raw(args, opts.callback or function() end)
    else
      return M.run(args, opts.callback or function() end)
    end
  end

  local ok, overseer = pcall(require, "overseer")
  if not ok then
    if opts.json == false then
      return M.run_raw(args, opts.callback or function() end)
    else
      return M.run(args, opts.callback or function() end)
    end
  end

  local cmd = vim.list_extend({ "sf" }, args)
  if opts.json ~= false then
    table.insert(cmd, "--json")
  end

  local components = { "default" }
  if opts.json ~= false then
    components = { "sf_log_parse_result", "default" }
  end

  local task = overseer.new_task({
    cmd = cmd,
    name = opts.name or ("SF: " .. table.concat(args, " ")),
    components = components,
  })

  if opts.callback then
    local output_lines = {}

    task:subscribe("on_output_lines", function(_, lines)
      for _, line in ipairs(lines) do
        table.insert(output_lines, line)
      end
    end)

    task:subscribe("on_complete", function(_, status, result)
      vim.schedule(function()
        if opts.json ~= false then
          -- Use parsed result from sf_log_parse_result component
          local sf_data = result and result.sf_data
          if sf_data then
            opts.callback(sf_data.success ~= false, { result = sf_data })
          else
            opts.callback(status == "SUCCESS", nil)
          end
        else
          -- Raw output mode
          local content = table.concat(output_lines, "\n")
          opts.callback(status == "SUCCESS", content)
        end
      end)
    end)
  end

  task:start()
  return task
end

return M
