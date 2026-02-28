local config = require("sf-log.config")
local utils = require("sf-log.utils")

local M = {}

--- Ensure snippet directory exists
local function snippet_dir()
  local dir = config.values.snippet_dir
  utils.ensure_dir(dir)
  return dir
end

--- Save current buffer or visual selection as a snippet
---@param name string|nil snippet name (prompts if nil)
function M.save(name)
  -- Get content — visual selection or full buffer
  local mode = vim.fn.mode()
  local content
  if mode == "v" or mode == "V" or mode == "\22" then
    content = utils.get_visual_selection()
  else
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    content = table.concat(lines, "\n")
  end

  if content == "" then
    vim.notify("SF Log: No content to save", vim.log.levels.WARN)
    return
  end

  local function do_save(snippet_name)
    if not snippet_name or snippet_name == "" then
      vim.notify("SF Log: Snippet name is required", vim.log.levels.WARN)
      return
    end

    -- Sanitize name
    snippet_name = snippet_name:gsub("[^%w%-_]", "_")

    local dir = snippet_dir()
    local path = dir .. "/" .. snippet_name .. ".apex"

    -- Add metadata header
    local header = string.format(
      "// Snippet: %s\n// Created: %s\n\n",
      snippet_name,
      os.date("%Y-%m-%d %H:%M:%S")
    )

    local f = io.open(path, "w")
    if not f then
      vim.notify("SF Log: Failed to write snippet to " .. path, vim.log.levels.ERROR)
      return
    end
    f:write(header .. content)
    f:close()

    vim.notify("SF Log: Snippet saved as '" .. snippet_name .. "'", vim.log.levels.INFO)
  end

  if name then
    do_save(name)
  else
    vim.ui.input({ prompt = "Snippet name: " }, do_save)
  end
end

--- List all saved snippets
---@return table[] list of {name, path, modified}
function M.list()
  local dir = snippet_dir()
  local entries = {}

  local handle = vim.uv.fs_scandir(dir)
  if not handle then return entries end

  while true do
    local name, type = vim.uv.fs_scandir_next(handle)
    if not name then break end
    if type == "file" and name:match("%.apex$") then
      local path = dir .. "/" .. name
      local stat = vim.uv.fs_stat(path)
      table.insert(entries, {
        name = name:gsub("%.apex$", ""),
        path = path,
        modified = stat and stat.mtime and stat.mtime.sec or 0,
      })
    end
  end

  -- Sort by most recently modified
  table.sort(entries, function(a, b) return a.modified > b.modified end)

  return entries
end

--- Load a snippet file's content
---@param path string
---@return string
function M.load(path)
  local f = io.open(path, "r")
  if not f then return "" end
  local content = f:read("*a")
  f:close()
  return content
end

--- Delete a snippet
---@param path string
function M.delete(path)
  local ok = os.remove(path)
  if ok then
    vim.notify("SF Log: Snippet deleted", vim.log.levels.INFO)
  else
    vim.notify("SF Log: Failed to delete snippet", vim.log.levels.ERROR)
  end
end

--- Open fzf-lua picker to browse and load snippets
function M.pick()
  local has_fzf, fzf = pcall(require, "fzf-lua")
  if not has_fzf then
    vim.notify("SF Log: fzf-lua is required for snippet browsing", vim.log.levels.ERROR)
    return
  end

  local snippets = M.list()
  if #snippets == 0 then
    vim.notify("SF Log: No snippets found. Use :SfSnippetSave to create one.", vim.log.levels.INFO)
    return
  end

  -- Build display entries
  local entries = {}
  local snippet_map = {}
  for _, s in ipairs(snippets) do
    local modified = os.date("%Y-%m-%d %H:%M", s.modified)
    local display = string.format("%-30s  %s", s.name, modified)
    table.insert(entries, display)
    snippet_map[display] = s
  end

  fzf.fzf_exec(entries, {
    prompt = "Snippets> ",
    winopts = {
      height = 0.5,
      width = 0.7,
      row = 0.3,
      preview = {
        layout = "vertical",
        vertical = "down:60%",
      },
    },
    previewer = "builtin",
    preview = function(items)
      if not items or #items == 0 then return {} end
      local snippet = snippet_map[items[1]]
      if not snippet then return {} end
      local content = M.load(snippet.path)
      return vim.split(content, "\n", { plain = true })
    end,
    actions = {
      ["default"] = function(selected)
        if not selected or #selected == 0 then return end
        local snippet = snippet_map[selected[1]]
        if not snippet then return end

        -- Load into Apex buffer
        local apex = require("sf-log.sf.apex")
        apex.open_buffer()
        if apex.apex_buf and vim.api.nvim_buf_is_valid(apex.apex_buf) then
          local content = M.load(snippet.path)
          local lines = vim.split(content, "\n", { plain = true })
          vim.api.nvim_buf_set_lines(apex.apex_buf, 0, -1, false, lines)
        end
      end,
      ["ctrl-d"] = function(selected)
        if not selected or #selected == 0 then return end
        local snippet = snippet_map[selected[1]]
        if not snippet then return end

        vim.ui.select({ "Yes", "No" }, {
          prompt = "Delete snippet '" .. snippet.name .. "'?",
        }, function(choice)
          if choice == "Yes" then
            M.delete(snippet.path)
            -- Re-open picker
            vim.defer_fn(function() M.pick() end, 100)
          end
        end)
      end,
    },
  })
end

return M
