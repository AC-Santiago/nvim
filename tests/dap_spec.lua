vim.opt.rtp:prepend(vim.fn.getcwd())

local dap = { adapters = {}, configurations = {}, listeners = { after = {}, before = {} } }
for _, event in ipairs({ "event_initialized", "event_terminated", "event_exited" }) do
    dap.listeners.after[event], dap.listeners.before[event] = {}, {}
end
local calls = {}
local function record(name)
    return function()
        calls[#calls + 1] = name
    end
end
dap.step_over = record("step_over")
package.loaded.dap = dap
package.loaded.dapui = { setup = record("setup"), open = record("open"), close = record("close") }
package.loaded["nvim-dap-virtual-text"] = { setup = record("virtual_text") }
package.loaded["dap.utils"] = {
    splitstr = function(text)
        return vim.split(text, " ")
    end,
}
package.loaded["utils.python"] = {
    path = function()
        return "/project/.venv/bin/python"
    end,
}

local command, notified = "/mason/adapter", 0
package.loaded["utils.language_tools"] = {
    command = function(tool)
        return command and command .. "/" .. tool.bin, "not found"
    end,
}
vim.notify = function()
    notified = notified + 1
end

local languages = require("configs.languages")
languages.python, languages.rust, languages.javascript = true, true, false
require("configs.dap")
assert(dap.adapters.python and not dap.adapters["pwa-node"], "only active languages register adapters")
assert(vim.fn.sign_getdefined("DapBreakpoint")[1].text:find("🛑"))

calls = {}
dap.listeners.after.event_initialized.dapui()
dap.listeners.before.event_terminated.dapui()
dap.listeners.before.event_exited.dapui()
assert(vim.deep_equal(calls, { "open", "close", "close" }))

local function adapter(config)
    local result
    dap.adapters.python(function(value)
        result = value
    end, config)
    result.enrich_config(config, function(enriched)
        config = enriched
    end)
    return result, config
end
local launch, config = adapter(dap.configurations.python[1])
assert(launch.command == "/mason/adapter/debugpy-adapter" and config.pythonPath == "/project/.venv/bin/python")
assert(dap.configurations.python[1].pythonPath == nil, "the interpreter is resolved on every launch")
assert(select(2, adapter({ request = "launch", python = "py" })).pythonPath == nil)
assert(adapter({ request = "attach", connect = { port = 5678 } }).port == 5678)

require("configs.dap.javascript")
local node
local function on_adapter(value)
    node = value
end
dap.adapters["pwa-node"](on_adapter)
assert(node.executable.command == "/mason/adapter/js-debug-adapter")
command, node = nil, nil
dap.adapters["pwa-node"](on_adapter)
dap.adapters.python(on_adapter, { request = "launch" })
assert(node == nil and notified == 2, "an unusable adapter is reported and never launched")
local filetypes = { javascript = 6, typescript = 6, javascriptreact = 6, typescriptreact = 6, vue = 2, svelte = 2 }
for filetype, count in pairs(filetypes) do
    assert(#dap.configurations[filetype] == count, filetype)
    for _, item in ipairs(dap.configurations[filetype]) do
        assert(item.name and dap.adapters[item.type], filetype)
    end
end
vim.fn.input = function()
    return "one two"
end
assert(vim.deep_equal(dap.configurations.typescript[2].args(), { "one", "two" }))

local spec = vim.iter(require("plugins.dap")):find(function(plugin)
    return plugin[1] == "mfussenegger/nvim-dap"
end)
local keys = {}
for _, key in ipairs(spec.keys) do
    assert(not keys[key[1]], "duplicate key " .. key[1])
    keys[key[1]] = key[2]
end
calls = {}
keys["<localleader>dO"]()
assert(vim.deep_equal(calls, { "step_over" }))
dap.continue = function(opts)
    config = opts.before({ name = "launch file" })
end
keys["<localleader>da"]()
assert(vim.deep_equal(config, { name = "launch file", args = { "one", "two" } }))

print("dap configuration checks passed")
