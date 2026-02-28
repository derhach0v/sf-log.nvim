local cli = require("sf-log.sf.cli")
local config = require("sf-log.config")

local M = {}

--- Fetch all authenticated orgs from sf cli
---@param callback fun(orgs: table[])
function M.list(callback)
  cli.run({ "org", "list" }, function(ok, data)
    if not ok then
      vim.notify("SF Log: Failed to list orgs: " .. tostring(data), vim.log.levels.ERROR)
      callback({})
      return
    end

    local orgs = {}
    local result = data.result or {}
    -- Flatten all org categories
    local categories = { "scratchOrgs", "nonScratchOrgs", "sandboxes", "devHubs", "other" }
    for _, cat in ipairs(categories) do
      if result[cat] then
        for _, org in ipairs(result[cat]) do
          table.insert(orgs, {
            alias = org.alias or "",
            username = org.username or "",
            name = org.name or "",
            status = org.connectedStatus or "Unknown",
            instance_url = org.instanceUrl or "",
            is_sandbox = org.isSandbox or false,
            is_scratch = org.isScratch or false,
            is_default = org.isDefaultUsername or false,
          })
        end
      end
    end

    callback(orgs)
  end)
end

--- Set default target org via sf config.
--- Also syncs to sf.nvim if available.
---@param alias string
---@param callback fun(ok: boolean)|nil
function M.set_default(alias, callback)
  cli.run({ "config", "set", "target-org=" .. alias }, function(ok, data)
    if ok then
      -- set_org() internally syncs to sf.nvim via integrations
      require("sf-log").set_org(alias)
    else
      vim.notify("SF Log: Failed to set target org: " .. tostring(data), vim.log.levels.ERROR)
    end
    if callback then callback(ok) end
  end)
end

--- Open fzf-lua picker to select an org
function M.pick()
  local has_fzf, fzf = pcall(require, "fzf-lua")
  if not has_fzf then
    vim.notify("SF Log: fzf-lua is required for org selection", vim.log.levels.ERROR)
    return
  end

  M.list(function(orgs)
    if #orgs == 0 then
      vim.notify("SF Log: No authenticated orgs found. Run 'sf org login web' first.", vim.log.levels.WARN)
      return
    end

    -- Build display entries
    local entries = {}
    local org_map = {}
    for _, org in ipairs(orgs) do
      local label = org.alias ~= "" and org.alias or org.username
      local tag = ""
      if org.is_default then tag = " *" end
      if org.is_sandbox then tag = tag .. " [sandbox]"
      elseif org.is_scratch then tag = tag .. " [scratch]"
      end

      local display = string.format(
        "%-20s  %-45s  %-25s  %s%s",
        org.alias ~= "" and org.alias or "-",
        org.username,
        org.name ~= "" and org.name or "-",
        org.status,
        tag
      )
      table.insert(entries, display)
      org_map[display] = org
    end

    fzf.fzf_exec(entries, {
      prompt = "SF Org> ",
      winopts = {
        height = 0.4,
        width = 0.8,
        row = 0.3,
      },
      actions = {
        ["default"] = function(selected)
          if not selected or #selected == 0 then return end
          local chosen = org_map[selected[1]]
          if not chosen then return end
          local target = chosen.alias ~= "" and chosen.alias or chosen.username
          M.set_default(target)
        end,
      },
    })
  end)
end

return M
