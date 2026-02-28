local utils = require("sf-log.utils")
local config = require("sf-log.config")

local M = {}

M.buf = nil
M.win = nil
M._logs = {}
M._loading = false

-- Column definitions: { name, width, field }
local COLUMNS = {
  { name = "Timestamp",   width = 19, field = "start_time" },
  { name = "Status",      width = 10, field = "status" },
  { name = "Duration",    width = 10, field = "duration_ms" },
  { name = "Size",        width = 10, field = "log_length" },
  { name = "Operation",   width = 30, field = "operation" },
  { name = "Request",     width = 14, field = "request" },
  { name = "Application", width = 16, field = "application" },
  { name = "Location",    width = 14, field = "location" },
  { name = "User",        width = 20, field = "log_user" },
}

local HEADER_OFFSET = 2 -- header line + separator line

--- Create the log table buffer
---@return number buf
function M.create()
  if M.buf and vim.api.nvim_buf_is_valid(M.buf) then
    return M.buf
  end

  M.buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_name(M.buf, "sf-log://table")

  vim.bo[M.buf].buftype = "nofile"
  vim.bo[M.buf].bufhidden = "hide"
  vim.bo[M.buf].swapfile = false
  vim.bo[M.buf].modifiable = false
  vim.bo[M.buf].filetype = "sflogtable"

  M._setup_keymaps()
  M._setup_highlights()

  return M.buf
end

--- Setup buffer-local keymaps
function M._setup_keymaps()
  local km = config.values.table_keymaps

  vim.keymap.set("n", km.fetch_log, function()
    M._on_enter()
  end, { buffer = M.buf, desc = "SF Log: Fetch & open log" })

  vim.keymap.set("n", km.refresh, function()
    require("sf-log").refresh()
  end, { buffer = M.buf, desc = "SF Log: Refresh list" })

  vim.keymap.set("n", km.collapse, function()
    require("sf-log.ui.layout").toggle_table()
  end, { buffer = M.buf, desc = "SF Log: Collapse table" })

  -- Navigation convenience
  vim.keymap.set("n", "j", function()
    local row = vim.api.nvim_win_get_cursor(0)[1]
    local max = vim.api.nvim_buf_line_count(M.buf)
    if row < max then
      vim.api.nvim_win_set_cursor(0, { row + 1, 0 })
    end
  end, { buffer = M.buf, desc = "SF Log: Next row" })

  vim.keymap.set("n", "k", function()
    local row = vim.api.nvim_win_get_cursor(0)[1]
    if row > HEADER_OFFSET + 1 then
      vim.api.nvim_win_set_cursor(0, { row - 1, 0 })
    end
  end, { buffer = M.buf, desc = "SF Log: Previous row" })
end

--- Setup highlight groups for the table
function M._setup_highlights()
  local ns = vim.api.nvim_create_namespace("sf_log_table")

  vim.api.nvim_set_hl(0, "SfLogTableHeader", { bold = true, link = "Title" })
  vim.api.nvim_set_hl(0, "SfLogTableSeparator", { link = "Comment" })
  vim.api.nvim_set_hl(0, "SfLogStatusSuccess", { link = "DiagnosticOk" })
  vim.api.nvim_set_hl(0, "SfLogStatusError", { link = "DiagnosticError" })
  vim.api.nvim_set_hl(0, "SfLogLoading", { italic = true, link = "Comment" })
  vim.api.nvim_set_hl(0, "SfLogSelected", { link = "CursorLine" })
end

--- Format a single row from a log entry
---@param log table
---@return string
local function format_row(log)
  local cells = {}
  for _, col in ipairs(COLUMNS) do
    local val = log[col.field]
    if col.field == "start_time" then
      val = utils.format_timestamp(val)
    elseif col.field == "duration_ms" then
      val = tostring(val or 0)
    elseif col.field == "log_length" then
      val = utils.format_size(val)
    else
      val = tostring(val or "")
    end
    table.insert(cells, utils.pad_right(val, col.width))
  end
  return " " .. table.concat(cells, " | ")
end

--- Build the header line
---@return string
local function format_header()
  local cells = {}
  for _, col in ipairs(COLUMNS) do
    table.insert(cells, utils.pad_right(col.name, col.width))
  end
  return " " .. table.concat(cells, " | ")
end

--- Build the separator line
---@return string
local function format_separator()
  local cells = {}
  for _, col in ipairs(COLUMNS) do
    table.insert(cells, string.rep("-", col.width))
  end
  return " " .. table.concat(cells, "-+-")
end

--- Render the log list into the buffer
---@param logs table[]
function M.render(logs)
  M._logs = logs

  if not M.buf or not vim.api.nvim_buf_is_valid(M.buf) then
    M.create()
  end

  local lines = {}

  -- Header
  table.insert(lines, format_header())
  table.insert(lines, format_separator())

  -- Data rows
  if #logs == 0 then
    table.insert(lines, "  No logs found. Press 'r' to refresh.")
  else
    for _, log in ipairs(logs) do
      table.insert(lines, format_row(log))
    end
  end

  vim.bo[M.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, lines)
  vim.bo[M.buf].modifiable = false

  -- Apply highlights
  M._apply_highlights(lines)

  -- Position cursor on first data row
  if M.win and vim.api.nvim_win_is_valid(M.win) then
    local target_row = math.min(HEADER_OFFSET + 1, #lines)
    pcall(vim.api.nvim_win_set_cursor, M.win, { target_row, 0 })
  end
end

--- Apply syntax highlights to the table buffer
---@param lines string[]
function M._apply_highlights(lines)
  local ns = vim.api.nvim_create_namespace("sf_log_table")
  vim.api.nvim_buf_clear_namespace(M.buf, ns, 0, -1)

  if #lines == 0 then return end

  -- Header
  vim.api.nvim_buf_add_highlight(M.buf, ns, "SfLogTableHeader", 0, 0, -1)
  -- Separator
  if #lines > 1 then
    vim.api.nvim_buf_add_highlight(M.buf, ns, "SfLogTableSeparator", 1, 0, -1)
  end

  -- Data rows — color based on status
  for i = HEADER_OFFSET, #lines - 1 do
    local log_idx = i - HEADER_OFFSET + 1
    local log = M._logs[log_idx]
    if log then
      local status = (log.status or ""):lower()
      if status == "success" then
        vim.api.nvim_buf_add_highlight(M.buf, ns, "SfLogStatusSuccess", i, 0, -1)
      elseif status:find("error") or status:find("fatal") then
        vim.api.nvim_buf_add_highlight(M.buf, ns, "SfLogStatusError", i, 0, -1)
      end
    end
  end
end

--- Handle Enter press — fetch and open the selected log.
--- Routes through overseer if available, otherwise direct jobstart.
function M._on_enter()
  local row = vim.api.nvim_win_get_cursor(0)[1]
  local log_idx = row - HEADER_OFFSET
  if log_idx < 1 or log_idx > #M._logs then
    return
  end

  local log = M._logs[log_idx]
  local sflog = require("sf-log")
  local org = sflog.get_org()
  if not org then return end

  vim.notify("SF Log: Fetching log " .. log.id:sub(1, 15) .. "...", vim.log.levels.INFO)

  local integrations = require("sf-log.integrations")

  local function on_fetched(ok, content)
    if not ok then return end
    require("sf-log.ui.log_viewer").show_log(log, content)
    require("sf-log.ui.layout").focus_viewer()
  end

  if integrations.use_overseer_for_log_fetch() then
    integrations.overseer().fetch_log(log.id, org, on_fetched)
  else
    require("sf-log.sf.logs").fetch_log(org, log.id, on_fetched)
  end
end

--- Show/hide loading indicator
---@param loading boolean
function M.set_loading(loading)
  M._loading = loading
  if not M.buf or not vim.api.nvim_buf_is_valid(M.buf) then return end

  if loading then
    vim.bo[M.buf].modifiable = true
    local line_count = vim.api.nvim_buf_line_count(M.buf)
    if line_count <= 2 then
      vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, {
        format_header(),
        format_separator(),
        "  Loading logs...",
      })
    end
    vim.bo[M.buf].modifiable = false
  end
end

--- Get the log entry at the current cursor position
---@return table|nil
function M.get_selected_log()
  if not M.win or not vim.api.nvim_win_is_valid(M.win) then
    return nil
  end
  local row = vim.api.nvim_win_get_cursor(M.win)[1]
  local idx = row - HEADER_OFFSET
  if idx >= 1 and idx <= #M._logs then
    return M._logs[idx]
  end
  return nil
end

--- Cleanup
function M.destroy()
  if M.buf and vim.api.nvim_buf_is_valid(M.buf) then
    vim.api.nvim_buf_delete(M.buf, { force = true })
  end
  M.buf = nil
  M.win = nil
  M._logs = {}
end

return M
