local dap = require("dap")

-- Sin intérprete, debugpy ejecutaría el programa con el Python de Mason.
local function use_project_python(config, on_config)
    if not (config.python or config.pythonPath) then
        config = vim.tbl_extend("force", config, { pythonPath = require("utils.python").path() })
    end
    on_config(config)
end

function dap.adapters.python(on_adapter, config)
    local adapter
    if config.request == "attach" then
        local target = config.connect or config
        adapter = { type = "server", host = target.host or "127.0.0.1", port = target.port }
    else
        local command = require("utils.dap_command")("python")
        if not command then
            return
        end
        adapter = { type = "executable", command = command }
    end
    adapter.enrich_config = use_project_python
    adapter.options = { source_filetype = "python" }
    on_adapter(adapter)
end
-- Nombre que usan los launch.json de VS Code.
dap.adapters.debugpy = dap.adapters.python

dap.configurations.python = {
    { type = "python", request = "launch", name = "launch file", program = "${file}" },
}
