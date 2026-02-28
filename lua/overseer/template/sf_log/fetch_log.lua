--- Overseer template: Fetch a Salesforce Debug Log
---@type overseer.TemplateFileDefinition
return {
  name = "SF: Fetch Debug Log",
  desc = "Download a Salesforce debug log by its record ID",
  params = {
    log_id = {
      type = "string",
      desc = "ApexLog record ID",
    },
    org = {
      type = "string",
      desc = "Target org alias or username",
    },
  },
  builder = function(params)
    return {
      cmd = { "sf", "apex", "get", "log", "--log-id", params.log_id, "-o", params.org },
      name = "SF: Fetch Log " .. (params.log_id or ""):sub(1, 10),
      components = {
        "default",
      },
    }
  end,
}
