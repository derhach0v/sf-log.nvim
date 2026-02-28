--- Overseer component that parses SF CLI JSON output from apex execution.
--- Accumulates stdout, parses JSON on completion, and populates task result
--- with structured Apex execution data.
---@type overseer.ComponentFileDefinition
return {
  desc = "Parse Salesforce CLI JSON output from apex execution",
  constructor = function()
    local output_lines = {}

    return {
      on_output_lines = function(self, task, lines)
        for _, line in ipairs(lines) do
          table.insert(output_lines, line)
        end
      end,

      on_pre_result = function(self, task)
        local raw = table.concat(output_lines, "\n")
        if raw == "" then
          return { sf_data = { success = false, error = "No output from sf CLI" } }
        end

        local ok, parsed = pcall(vim.json.decode, raw)
        if not ok then
          -- Not JSON — might be raw log output or error text
          return { sf_data = { success = false, error = raw:sub(1, 500) } }
        end

        -- SF CLI JSON envelope: { status: 0, result: { ... } }
        if parsed.status and parsed.status ~= 0 then
          return {
            sf_data = {
              success = false,
              error = parsed.message or parsed.name or "Unknown SF CLI error",
            },
          }
        end

        local result = parsed.result or {}
        return {
          sf_data = {
            success = result.success ~= false,
            compiled = result.compiled,
            compile_problem = result.compileProblem,
            exception_message = result.exceptionMessage,
            exception_stack = result.exceptionStackTrace,
            logs = result.logs or "",
            line = result.line,
            column = result.column,
          },
        }
      end,

      on_reset = function(self, task)
        output_lines = {}
      end,
    }
  end,
}
