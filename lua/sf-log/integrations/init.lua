local config = require("sf-log.config")

local M = {}

M.has_sf_nvim = false
M.has_overseer = false

M._sf_nvim = nil
M._overseer = nil

--- Detect and initialize available integrations
function M.setup()
  local int_cfg = config.values.integrations

  -- Detect sf.nvim
  if int_cfg.sf_nvim.enabled then
    local ok, _ = pcall(require, "sf")
    if ok then
      M.has_sf_nvim = true
      M._sf_nvim = require("sf-log.integrations.sf_nvim")
      M._sf_nvim.setup()
    end
  end

  -- Detect overseer.nvim
  if int_cfg.overseer.enabled then
    local ok, _ = pcall(require, "overseer")
    if ok then
      M.has_overseer = true
      M._overseer = require("sf-log.integrations.overseer")
      M._overseer.setup()
    end
  end

  if config.values.notify then
    local parts = {}
    if M.has_sf_nvim then table.insert(parts, "sf.nvim") end
    if M.has_overseer then table.insert(parts, "overseer.nvim") end
    if #parts > 0 then
      vim.notify("SF Log: integrations active: " .. table.concat(parts, ", "), vim.log.levels.INFO)
    end
  end
end

--- Get the sf.nvim integration module (or nil)
---@return table|nil
function M.sf()
  return M._sf_nvim
end

--- Get the overseer integration module (or nil)
---@return table|nil
function M.overseer()
  return M._overseer
end

--- Should we use sf.nvim for apex execution?
---@return boolean
function M.use_sf_nvim_for_apex()
  return M.has_sf_nvim and config.values.integrations.sf_nvim.use_for_apex
end

--- Should we use overseer for apex execution?
--- (only when sf.nvim is NOT handling apex)
---@return boolean
function M.use_overseer_for_apex()
  if M.use_sf_nvim_for_apex() then return false end
  return M.has_overseer and config.values.integrations.overseer.apex_execution
end

--- Should we use overseer for log fetching?
---@return boolean
function M.use_overseer_for_log_fetch()
  return M.has_overseer and config.values.integrations.overseer.log_fetching
end

--- Should we sync org with sf.nvim?
---@return boolean
function M.sync_org()
  return M.has_sf_nvim and config.values.integrations.sf_nvim.sync_org
end

return M
