local cli = require("sf-log.sf.cli")
local utils = require("sf-log.utils")

local M = {}

M.apex_buf = nil
M.result_buf = nil
M.result_win = nil

--- Open a dedicated Apex execution buffer
function M.open_buffer()
  -- Reuse existing buffer if valid
  if M.apex_buf and vim.api.nvim_buf_is_valid(M.apex_buf) then
    -- Find a window showing this buffer, or open in current window
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_buf(win) == M.apex_buf then
        vim.api.nvim_set_current_win(win)
        return
      end
    end
    -- No window found, open in a new split
    vim.cmd("vsplit")
    vim.api.nvim_win_set_buf(0, M.apex_buf)
    return
  end

  -- Create new buffer
  vim.cmd("vsplit")
  M.apex_buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_win_set_buf(0, M.apex_buf)

  pcall(vim.api.nvim_buf_set_name, M.apex_buf, "SfApex://scratch")

  vim.bo[M.apex_buf].buftype = "nofile"
  vim.bo[M.apex_buf].bufhidden = "hide"
  vim.bo[M.apex_buf].swapfile = false
  vim.bo[M.apex_buf].filetype = "apex"
  vim.bo[M.apex_buf].modifiable = true

  -- Set initial content
  vim.api.nvim_buf_set_lines(M.apex_buf, 0, -1, false, {
    "// Anonymous Apex - Press <leader>sr to execute",
    "// Or use :SfApexRun",
    "",
    "System.debug('Hello from SF Log Viewer!');",
  })

  -- Buffer-local keymap to execute
  vim.keymap.set("n", "<leader>sr", function()
    M.run_buffer()
  end, { buffer = M.apex_buf, desc = "SF Log: Execute Apex buffer" })
end

--- Execute the contents of the Apex buffer
function M.run_buffer()
  if not M.apex_buf or not vim.api.nvim_buf_is_valid(M.apex_buf) then
    vim.notify("SF Log: No Apex buffer open. Use :SfApex first.", vim.log.levels.WARN)
    return
  end

  local lines = vim.api.nvim_buf_get_lines(M.apex_buf, 0, -1, false)
  local code = table.concat(lines, "\n")
  M._execute(code)
end

--- Execute the visual selection as anonymous Apex
function M.run_visual()
  local code = utils.get_visual_selection()
  if code == "" then
    vim.notify("SF Log: No text selected", vim.log.levels.WARN)
    return
  end
  M._execute(code)
end

--- Execute Apex code string.
--- Routes through: sf.nvim -> overseer -> direct jobstart (in priority order).
---@param code string
---@param use_selection boolean|nil whether this was from a visual selection
function M._execute(code, use_selection)
  local integrations = require("sf-log.integrations")

  -- Route 1: sf.nvim — delegate entirely, output goes to sf.nvim's terminal
  if integrations.use_sf_nvim_for_apex() then
    if not M.apex_buf or not vim.api.nvim_buf_is_valid(M.apex_buf) then
      -- Need a buffer for sf.nvim to read from
      M.open_buffer()
      vim.api.nvim_buf_set_lines(M.apex_buf, 0, -1, false, vim.split(code, "\n", { plain = true }))
    end
    integrations.sf().run_anonymous(M.apex_buf, use_selection or false)
    return
  end

  local sflog = require("sf-log")
  local org = sflog.get_org()
  if not org then return end

  -- Write code to temp file (needed for both overseer and direct modes)
  local tmpfile = vim.fn.tempname() .. ".apex"
  local f = io.open(tmpfile, "w")
  if not f then
    vim.notify("SF Log: Failed to create temp file", vim.log.levels.ERROR)
    return
  end
  f:write(code)
  f:close()

  vim.notify("SF Log: Executing anonymous Apex...", vim.log.levels.INFO)

  -- Route 2: overseer — run as a tracked task, show result in our float
  if integrations.use_overseer_for_apex() then
    integrations.overseer().execute_apex(tmpfile, org, function(ok, sf_data)
      if not ok then
        M._show_result({
          success = false,
          error = sf_data and sf_data.error or "Task failed",
          compiled = sf_data and sf_data.compiled,
          compile_problem = sf_data and sf_data.compile_problem,
          exception_message = sf_data and sf_data.exception_message,
          exception_stack = sf_data and sf_data.exception_stack,
          logs = sf_data and sf_data.logs or "",
        })
      else
        M._show_result({
          success = true,
          compiled = true,
          logs = sf_data and sf_data.logs or "",
        })
      end
    end)
    return
  end

  -- Route 3: direct jobstart (standalone, no integrations)
  cli.run({ "apex", "run", "--file", tmpfile, "-o", org }, function(ok, data)
    os.remove(tmpfile)

    if not ok then
      M._show_result({
        success = false,
        error = tostring(data),
      })
      return
    end

    local result = data.result or {}
    M._show_result({
      success = result.success or false,
      compiled = result.compiled or false,
      compile_problem = result.compileProblem,
      exception_message = result.exceptionMessage,
      exception_stack = result.exceptionStackTrace,
      logs = result.logs or "",
    })
  end)
end

--- Show execution result in a floating window
---@param result table
function M._show_result(result)
  local lines = {}

  if result.success then
    table.insert(lines, "=== Execution Successful ===")
    table.insert(lines, "")
  else
    table.insert(lines, "=== Execution Failed ===")
    table.insert(lines, "")

    if result.error then
      table.insert(lines, "Error: " .. result.error)
      table.insert(lines, "")
    end

    if result.compiled == false and result.compile_problem then
      table.insert(lines, "Compile Error:")
      table.insert(lines, "  " .. result.compile_problem)
      table.insert(lines, "")
    end

    if result.exception_message then
      table.insert(lines, "Exception:")
      table.insert(lines, "  " .. result.exception_message)
      table.insert(lines, "")
    end

    if result.exception_stack then
      table.insert(lines, "Stack Trace:")
      for _, line in ipairs(vim.split(result.exception_stack, "\n", { plain = true })) do
        table.insert(lines, "  " .. line)
      end
      table.insert(lines, "")
    end
  end

  -- Append log output
  if result.logs and result.logs ~= "" then
    table.insert(lines, "--- Debug Log ---")
    for _, line in ipairs(vim.split(result.logs, "\n", { plain = true })) do
      table.insert(lines, line)
    end
  end

  -- Create or reuse result buffer
  if not M.result_buf or not vim.api.nvim_buf_is_valid(M.result_buf) then
    M.result_buf = vim.api.nvim_create_buf(false, true)
    vim.bo[M.result_buf].buftype = "nofile"
    vim.bo[M.result_buf].bufhidden = "wipe"
    vim.bo[M.result_buf].swapfile = false
  end

  vim.bo[M.result_buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.result_buf, 0, -1, false, lines)
  vim.bo[M.result_buf].modifiable = false
  vim.bo[M.result_buf].filetype = "sflog"

  -- Close existing result window
  if M.result_win and vim.api.nvim_win_is_valid(M.result_win) then
    vim.api.nvim_win_close(M.result_win, true)
  end

  -- Open floating window
  local width = math.min(100, vim.o.columns - 10)
  local height = math.min(#lines + 2, vim.o.lines - 10)
  local float_cfg = utils.float_config(width, height)
  float_cfg.title = result.success and " Apex Result (Success) " or " Apex Result (Failed) "
  float_cfg.title_pos = "center"

  M.result_win = vim.api.nvim_open_win(M.result_buf, true, float_cfg)

  -- Close on q or Escape
  vim.keymap.set("n", "q", function()
    if M.result_win and vim.api.nvim_win_is_valid(M.result_win) then
      vim.api.nvim_win_close(M.result_win, true)
    end
  end, { buffer = M.result_buf })

  vim.keymap.set("n", "<Esc>", function()
    if M.result_win and vim.api.nvim_win_is_valid(M.result_win) then
      vim.api.nvim_win_close(M.result_win, true)
    end
  end, { buffer = M.result_buf })
end

return M
