--- Overseer template: Execute Anonymous Apex
---@type overseer.TemplateFileDefinition
return {
  name = "SF: Execute Anonymous Apex",
  desc = "Run anonymous Apex code via the Salesforce CLI",
  params = {
    file = {
      type = "string",
      desc = "Path to .apex file containing anonymous Apex code",
    },
    org = {
      type = "string",
      desc = "Target org alias or username",
    },
  },
  builder = function(params)
    return {
      cmd = { "sf", "apex", "run", "--file", params.file, "-o", params.org, "--json" },
      name = "SF: Execute Apex",
      components = {
        "sf_log_parse_result",
        { "on_complete_notify", statuses = { "FAILURE" } },
        "default",
      },
    }
  end,
}
