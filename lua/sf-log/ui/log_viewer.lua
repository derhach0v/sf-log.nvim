local utils = require("sf-log.utils")

local M = {}

M.buf = nil
M.win = nil
M._current_log = nil

--- Create the log viewer buffer
---@return number buf
function M.create()
  if M.buf and vim.api.nvim_buf_is_valid(M.buf) then
    return M.buf
  end

  M.buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_name(M.buf, "sf-log://viewer")

  vim.bo[M.buf].buftype = "nofile"
  vim.bo[M.buf].bufhidden = "hide"
  vim.bo[M.buf].swapfile = false
  vim.bo[M.buf].filetype = "sflog"

  -- Show welcome message
  vim.bo[M.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, {
    "-- SF Log Viewer --",
    "",
    "Select a log from the table below and press <Enter> to view it.",
    "",
    "Keybindings:",
    "  <leader>sf  - Toggle this viewer",
    "  SS          - Select org",
    "  r           - Refresh log list (in table)",
    "  q           - Collapse/expand table",
    "  <leader>sa  - Open Apex execution buffer",
    "  <leader>se  - Execute selected Apex (visual)",
    "  <leader>sn  - Browse snippets",
    "  <leader>sN  - Save snippet",
    "  <leader>st  - Toggle auto-fetch",
    "  <leader>si  - Cycle auto-fetch interval",
  })
  vim.bo[M.buf].modifiable = false

  return M.buf
end

--- Show a log's content in the viewer buffer
---@param log table log entry metadata (id, operation, start_time, etc.)
---@param content string raw log content
function M.show_log(log, content)
  M._current_log = log

  if not M.buf or not vim.api.nvim_buf_is_valid(M.buf) then
    M.create()
  end

  -- Update buffer name with log info
  local name = string.format("sf-log://%s [%s]",
    log.id:sub(1, 15),
    utils.truncate(log.operation or "", 30)
  )
  pcall(vim.api.nvim_buf_set_name, M.buf, name)

  -- Set content
  local lines = vim.split(content, "\n", { plain = true })
  vim.bo[M.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, lines)
  -- Keep modifiable so user can use normal vim editing/searching
  vim.bo[M.buf].modified = false
  vim.bo[M.buf].filetype = "sflog"

  -- Move cursor to top
  if M.win and vim.api.nvim_win_is_valid(M.win) then
    pcall(vim.api.nvim_win_set_cursor, M.win, { 1, 0 })
  end
end

--- Clear the viewer
function M.clear()
  M._current_log = nil
  if not M.buf or not vim.api.nvim_buf_is_valid(M.buf) then return end

  vim.bo[M.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, {})
  vim.bo[M.buf].modifiable = false
  pcall(vim.api.nvim_buf_set_name, M.buf, "sf-log://viewer")
end

--- Get the currently displayed log metadata
---@return table|nil
function M.get_current_log()
  return M._current_log
end

--- Cleanup
function M.destroy()
  if M.buf and vim.api.nvim_buf_is_valid(M.buf) then
    vim.api.nvim_buf_delete(M.buf, { force = true })
  end
  M.buf = nil
  M.win = nil
  M._current_log = nil
end

return M
