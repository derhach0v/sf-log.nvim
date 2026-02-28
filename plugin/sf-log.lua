if vim.g.loaded_sf_log then
  return
end
vim.g.loaded_sf_log = true

vim.api.nvim_create_user_command("SfLog", function()
  require("sf-log").toggle()
end, { desc = "Toggle Salesforce Log Viewer" })

vim.api.nvim_create_user_command("SfLogRefresh", function()
  require("sf-log").refresh()
end, { desc = "Refresh Salesforce log list" })

vim.api.nvim_create_user_command("SfOrg", function()
  require("sf-log.sf.orgs").pick()
end, { desc = "Select Salesforce org" })

vim.api.nvim_create_user_command("SfApex", function()
  require("sf-log.sf.apex").open_buffer()
end, { desc = "Open Apex execution buffer" })

vim.api.nvim_create_user_command("SfApexRun", function()
  require("sf-log.sf.apex").run_buffer()
end, { desc = "Execute current Apex buffer" })

vim.api.nvim_create_user_command("SfSnippets", function()
  require("sf-log.snippets").pick()
end, { desc = "Browse Apex snippets" })

vim.api.nvim_create_user_command("SfSnippetSave", function(args)
  require("sf-log.snippets").save(args.args ~= "" and args.args or nil)
end, { nargs = "?", desc = "Save current buffer as Apex snippet" })

vim.api.nvim_create_user_command("SfAutoFetch", function(args)
  local af = require("sf-log.autofetch")
  local action = args.args
  if action == "on" then
    af.start()
  elseif action == "off" then
    af.stop()
  else
    af.toggle()
  end
end, {
  nargs = "?",
  complete = function() return { "on", "off", "toggle" } end,
  desc = "Control auto-fetch",
})

vim.api.nvim_create_user_command("SfAutoFetchInterval", function(args)
  local af = require("sf-log.autofetch")
  local interval = tonumber(args.args)
  if interval then
    af.set_interval(interval)
  else
    af.cycle_interval()
  end
end, {
  nargs = "?",
  complete = function() return { "5", "15", "30", "60" } end,
  desc = "Set auto-fetch interval",
})
