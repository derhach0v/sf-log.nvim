local config = require("sf-log.config")
local log_table = require("sf-log.ui.log_table")
local log_viewer = require("sf-log.ui.log_viewer")

local M = {}

M._saved_win = nil
M._tab = nil
M._table_visible = true

--- Open the full log viewer layout
--- Creates a new tab with: top = log viewer, bottom = log table
function M.open()
  -- Save current window to restore on close
  M._saved_win = vim.api.nvim_get_current_win()

  -- Create a new tab for the log viewer
  vim.cmd("tabnew")
  M._tab = vim.api.nvim_get_current_tabpage()

  -- The new tab starts with one window — use it for the viewer
  local viewer_win = vim.api.nvim_get_current_win()
  local viewer_buf = log_viewer.create()
  vim.api.nvim_win_set_buf(viewer_win, viewer_buf)
  log_viewer.win = viewer_win

  -- Create a horizontal split at the bottom for the table
  local table_height = config.values.layout.table_height
  vim.cmd("botright " .. table_height .. "split")
  local table_win = vim.api.nvim_get_current_win()
  local table_buf = log_table.create()
  vim.api.nvim_win_set_buf(table_win, table_buf)
  log_table.win = table_win

  -- Fix the table height
  vim.wo[table_win].winfixheight = true
  vim.wo[table_win].number = false
  vim.wo[table_win].relativenumber = false
  vim.wo[table_win].signcolumn = "no"
  vim.wo[table_win].cursorline = true

  -- Viewer window options
  vim.wo[viewer_win].number = true
  vim.wo[viewer_win].relativenumber = true
  vim.wo[viewer_win].signcolumn = "no"
  vim.wo[viewer_win].wrap = false

  M._table_visible = true

  -- Focus the table
  vim.api.nvim_set_current_win(table_win)

  -- Set up autocmd to detect when the tab is closed
  vim.api.nvim_create_autocmd("TabClosed", {
    callback = function()
      if M._tab and not M._tab_exists() then
        M._cleanup()
      end
    end,
    once = true,
  })
end

--- Close the log viewer layout
function M.close()
  -- Close the tab
  if M._tab and M._tab_exists() then
    -- Get all windows in the tab and close them
    local wins = vim.api.nvim_tabpage_list_wins(M._tab)
    for _, win in ipairs(wins) do
      if vim.api.nvim_win_is_valid(win) then
        -- Check we're not closing the last window in nvim
        local all_wins = vim.api.nvim_list_wins()
        if #all_wins > 1 then
          vim.api.nvim_win_close(win, true)
        end
      end
    end
  end

  M._cleanup()

  -- Restore previous window
  if M._saved_win and vim.api.nvim_win_is_valid(M._saved_win) then
    vim.api.nvim_set_current_win(M._saved_win)
  end
end

--- Toggle the table pane visibility
function M.toggle_table()
  if M._table_visible then
    M._collapse_table()
  else
    M._expand_table()
  end
end

--- Collapse (hide) the table pane
function M._collapse_table()
  if log_table.win and vim.api.nvim_win_is_valid(log_table.win) then
    vim.api.nvim_win_close(log_table.win, false)
    log_table.win = nil
    M._table_visible = false
  end
end

--- Expand (show) the table pane
function M._expand_table()
  if not M._tab or not M._tab_exists() then return end

  -- Focus the viewer first
  if log_viewer.win and vim.api.nvim_win_is_valid(log_viewer.win) then
    vim.api.nvim_set_current_win(log_viewer.win)
  end

  -- Create bottom split for table
  local table_height = config.values.layout.table_height
  vim.cmd("botright " .. table_height .. "split")
  local table_win = vim.api.nvim_get_current_win()

  -- Reuse or recreate the table buffer
  local table_buf = log_table.create()
  vim.api.nvim_win_set_buf(table_win, table_buf)
  log_table.win = table_win

  vim.wo[table_win].winfixheight = true
  vim.wo[table_win].number = false
  vim.wo[table_win].relativenumber = false
  vim.wo[table_win].signcolumn = "no"
  vim.wo[table_win].cursorline = true

  M._table_visible = true

  -- Re-render with current data
  local sflog = require("sf-log")
  if #sflog.state.log_entries > 0 then
    log_table.render(sflog.state.log_entries)
  end
end

--- Focus the viewer window
function M.focus_viewer()
  if log_viewer.win and vim.api.nvim_win_is_valid(log_viewer.win) then
    vim.api.nvim_set_current_win(log_viewer.win)
  end
end

--- Focus the table window
function M.focus_table()
  if log_table.win and vim.api.nvim_win_is_valid(log_table.win) then
    vim.api.nvim_set_current_win(log_table.win)
  end
end

--- Check if the layout is still valid (windows exist)
---@return boolean
function M.is_valid()
  return M._tab ~= nil
    and M._tab_exists()
    and log_viewer.win ~= nil
    and vim.api.nvim_win_is_valid(log_viewer.win)
end

--- Check if our tab still exists
---@return boolean
function M._tab_exists()
  if not M._tab then return false end
  for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
    if tab == M._tab then return true end
  end
  return false
end

--- Internal cleanup
function M._cleanup()
  log_table.win = nil
  log_viewer.win = nil
  M._tab = nil
  M._table_visible = true
  require("sf-log").state.is_open = false
end

return M
