--- sf.nvim integration
--- Provides bidirectional org sync and apex execution delegation.
local M = {}

function M.setup()
  -- Nothing to initialize; sf.nvim manages its own lifecycle.
end

--- Check if sf.nvim is actually loaded and functional
---@return boolean
function M.is_available()
  local ok, _ = pcall(require, "sf")
  return ok
end

--- Read sf.nvim's current target org.
--- Returns nil if sf.nvim has no org set (wraps the error it throws).
---@return string|nil
function M.get_target_org()
  local ok, sf = pcall(require, "sf")
  if not ok then return nil end

  -- sf.nvim's get_target_org() errors if target_org is empty
  local success, org = pcall(sf.get_target_org)
  if success and org and org ~= "" then
    return org
  end
  return nil
end

--- Sync our org selection into sf.nvim's internal state.
--- Updates sf.nvim's util.target_org so both plugins agree.
---@param alias string the org alias or username
function M.sync_org_to_sf_nvim(alias)
  -- Update sf.nvim's internal state directly
  local ok, util = pcall(require, "sf.util")
  if ok and util then
    util.target_org = alias
  end
end

--- Check if sf.nvim's org differs from ours (user changed via :SF).
--- If so, return the new org so our plugin can sync.
---@param our_org string|nil our current org
---@return string|nil changed_org returns the sf.nvim org if different, nil if same
function M.check_org_drift(our_org)
  local sf_org = M.get_target_org()
  if sf_org and sf_org ~= "" and sf_org ~= our_org then
    return sf_org
  end
  return nil
end

--- Execute anonymous Apex by delegating to sf.nvim's terminal.
--- sf.nvim's run_anonymous_stdin() reads from the current buffer,
--- so we must ensure the apex buffer is focused first.
---@param apex_buf number the buffer containing Apex code
---@param use_selection boolean if true, execute visual selection only
function M.run_anonymous(apex_buf, use_selection)
  local ok, sf = pcall(require, "sf")
  if not ok then
    vim.notify("SF Log: sf.nvim not available for apex execution", vim.log.levels.ERROR)
    return
  end

  -- Ensure the apex buffer is displayed and focused
  local target_win = nil
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_get_buf(win) == apex_buf then
      target_win = win
      break
    end
  end

  if target_win then
    vim.api.nvim_set_current_win(target_win)
  else
    -- Open the buffer in a split so sf.nvim can read it
    vim.cmd("vsplit")
    vim.api.nvim_win_set_buf(0, apex_buf)
  end

  -- Delegate to sf.nvim — output goes to its terminal (or overseer if sf.nvim has it enabled)
  sf.run_anonymous_stdin(use_selection)
end

--- Execute anonymous Apex from the current file via sf.nvim.
--- Uses sf.nvim's run_anonymous() which runs `sf apex run -f <current file>`.
function M.run_anonymous_file()
  local ok, sf = pcall(require, "sf")
  if not ok then
    vim.notify("SF Log: sf.nvim not available for apex execution", vim.log.levels.ERROR)
    return
  end
  sf.run_anonymous()
end

return M
