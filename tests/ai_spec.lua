vim.opt.rtp:prepend(vim.fn.getcwd())
local root = assert(vim.uv.fs_mkdtemp(vim.fn.tempname() .. "-ai-XXXXXX"))
local stdpath, has, windows = vim.fn.stdpath, vim.fn.has, 0
vim.fn.stdpath = function(kind)
    return kind == "data" and root or stdpath(kind)
end
vim.fn.has = function(feature)
    return feature == "win32" and windows or has(feature)
end

local answers, prompts, notice = {}, {}, nil
vim.ui.input = function(opts, done)
    prompts[#prompts + 1] = opts
    done(table.remove(answers, 1))
end
vim.notify = function(message)
    notice = message
end

local sidekick, toggled = { cli = { tools = {} } }, nil
package.loaded["sidekick.config"] = sidekick
package.loaded["sidekick.cli"] = {
    toggle = function(opts)
        toggled = opts.name
    end,
}

local ai = require("utils.ai_cli")
assert(vim.tbl_isempty(ai.tools()), "no custom CLI by default")
answers = { "" }
ai.add()
assert(vim.tbl_isempty(ai.tools()) and not toggled, "an empty command changes nothing")

local command = '"/opt/mi agente/agente.exe" chat --modo "muy rápido"'
answers = { command, "trabajo" }
ai.add()
assert(prompts[#prompts].default == "agente", "the name defaults to the program")
assert(toggled == "trabajo" and sidekick.cli.tools.trabajo, "the new CLI opens without restarting")
assert(vim.deep_equal(ai.tools().trabajo.cmd, { "sh", "-c", command }))
windows = 1
assert(vim.deep_equal(ai.tools().trabajo.cmd, { "cmd.exe", "/s", "/c", '"' .. command .. '"' }))
windows = 0

local store = vim.fs.joinpath(root, "ai_cli.json")
vim.fn.writefile({ "{ roto" }, store)
assert(vim.tbl_isempty(ai.tools()) and notice:find("ai_cli.json", 1, true), "a broken file is reported")
answers = { "otro", "otro" }
assert(not pcall(ai.add) and vim.fn.readfile(store)[1] == "{ roto", "a broken file is never overwritten")

local replies, sent = {}, nil
vim.fn.executable = function(name)
    return replies[name] and 1 or 0
end
vim.system = function(cmd, _, done)
    if done then
        sent = cmd
        return done({ code = 0, stdout = "", stderr = "" })
    end
    return {
        wait = function()
            return { code = 0, stdout = vim.json.encode(replies[cmd[1]]) }
        end,
    }
end
vim.schedule = function(callback)
    callback()
end
local offered
vim.ui.select = function(items, _, done)
    offered = vim.tbl_map(function(item)
        return item.name
    end, items)
    done(items[1])
end

local herdr = require("utils.herdr")
local file = vim.fs.joinpath(root, "demo.lua")
vim.fn.writefile({ "uno", "dos", "tres" }, file)
vim.cmd.edit(file)
file = vim.api.nvim_buf_get_name(0)

herdr.send()
assert(notice:find("No hay ninguna IA", 1, true) and not sent)

vim.env.HERDR_PANE_ID, vim.env.HC_TERMINAL_ID = "w1:p1", "t1"
replies.herdr = { result = { panes = { { pane_id = "w1:p1", agent = "claude" }, { pane_id = "w1:p2" } } } }
answers = { "explica" }
herdr.send()
assert(vim.deep_equal(sent, { "herdr", "pane", "send-text", "w1:p2", "En " .. file .. ": explica" }), vim.inspect(sent))
assert(notice:find("Pulsa Enter", 1, true), "an unrecognized pane only gets a draft")

replies.herdr.result.panes[2].agent = "codex"
replies.hc = {
    terminals = {
        { address = "t1", agent = "nvim" },
        { address = "t2", agent = "pwsh.exe" },
        { address = "t3", agent = "agente" },
    },
}
answers = { "-v" }
vim.cmd("normal! 3GVk")
herdr.send()
assert(vim.deep_equal(offered, { "codex", "agente" }), "shells and the current pane are not offered")
assert(vim.deep_equal(sent, { "herdr", "agent", "prompt", "w1:p2", "En " .. file .. ":2-3: -v" }), vim.inspect(sent))

sent, answers = nil, { " " }
herdr.send()
assert(not sent, "an empty message cancels")

vim.cmd("normal! \27")
vim.api.nvim_buf_set_lines(0, 0, 1, false, { "cambio" })
herdr.send()
assert(not sent and notice:find("Guarda el archivo", 1, true), "unsaved changes are not sent")

vim.cmd("bwipeout!")
vim.fn.delete(root, "rf")
print("ai checks passed")
