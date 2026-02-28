local M = {}

--- Parse ISO 8601 timestamp to readable format
---@param iso string e.g. "2024-01-15T14:30:00.000+0000"
---@return string formatted e.g. "2024-01-15 14:30:00"
function M.format_timestamp(iso)
  if not iso or iso == "" then return "" end
  -- Extract date and time parts from ISO format
  local y, mo, d, h, mi, s = iso:match("(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)")
  if not y then return iso end
  return string.format("%s-%s-%s %s:%s:%s", y, mo, d, h, mi, s)
end

--- Format byte size to human-readable string
---@param bytes number
---@return string
function M.format_size(bytes)
  if not bytes or bytes == 0 then return "0 B" end
  bytes = tonumber(bytes) or 0
  if bytes < 1024 then
    return string.format("%d B", bytes)
  elseif bytes < 1024 * 1024 then
    return string.format("%.1f KB", bytes / 1024)
  else
    return string.format("%.1f MB", bytes / (1024 * 1024))
  end
end

--- Pad a string to a fixed width (right-padded)
---@param str string
---@param width number
---@return string
function M.pad_right(str, width)
  str = str or ""
  if #str >= width then
    return str:sub(1, width)
  end
  return str .. string.rep(" ", width - #str)
end

--- Truncate string with ellipsis if too long
---@param str string
---@param width number
---@return string
function M.truncate(str, width)
  str = str or ""
  if #str <= width then return str end
  if width <= 3 then return str:sub(1, width) end
  return str:sub(1, width - 3) .. "..."
end

--- Ensure a directory exists (mkdir -p)
---@param path string
function M.ensure_dir(path)
  vim.fn.mkdir(path, "p")
end

--- Get text from the current visual selection
---@return string
function M.get_visual_selection()
  -- Exit visual mode to update marks
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "x", false)

  local start_pos = vim.api.nvim_buf_get_mark(0, "<")
  local end_pos = vim.api.nvim_buf_get_mark(0, ">")
  local start_row = start_pos[1]
  local end_row = end_pos[1]

  if start_row == 0 and end_row == 0 then
    return ""
  end

  local lines = vim.api.nvim_buf_get_lines(0, start_row - 1, end_row, false)
  if #lines == 0 then return "" end

  -- Trim the last line to the end column
  local end_col = end_pos[2]
  if end_col < #lines[#lines] then
    lines[#lines] = lines[#lines]:sub(1, end_col + 1)
  end
  -- Trim the first line to the start column
  local start_col = start_pos[2]
  if start_col > 0 then
    lines[1] = lines[1]:sub(start_col + 1)
  end

  return table.concat(lines, "\n")
end

--- Format duration in milliseconds
---@param ms number|string
---@return string
function M.format_duration(ms)
  ms = tonumber(ms) or 0
  if ms < 1000 then
    return string.format("%d ms", ms)
  elseif ms < 60000 then
    return string.format("%.1f s", ms / 1000)
  else
    return string.format("%.1f m", ms / 60000)
  end
end

--- Create a centered floating window config
---@param width number
---@param height number
---@return table
function M.float_config(width, height)
  local ui = vim.api.nvim_list_uis()[1]
  return {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((ui.height - height) / 2),
    col = math.floor((ui.width - width) / 2),
    style = "minimal",
    border = "rounded",
  }
end

return M
