vim.opt.rtp:prepend(vim.fn.getcwd())
local root = vim.fn.tempname()
vim.opt.packpath:prepend(root)

local function fixture(name, lines)
    local directory = ("%s/pack/test/opt/%s/plugin"):format(root, name)
    vim.fn.mkdir(directory, "p")
    vim.fn.writefile(lines, directory .. "/init.lua")
end

fixture("eager", {})
fixture("dependency", { "vim.g.dependency = true" })
fixture("command", {
    "assert(vim.g.dependency, 'dependency loads first')",
    "vim.api.nvim_create_user_command('Demo', function(c) vim.g.demo = { c.args, c.bang, c.line1, c.line2 } end, { nargs = '*', bang = true, range = true })",
})
fixture("event", {})
fixture("key", {})

local requested
vim.pack.add = function(specs)
    requested = specs
end

local pack = require("pack")
local order = {}
local function track(name)
    return function()
        order[#order + 1] = name
    end
end
pack.add({
    { "demo/eager", config = track("eager") },
    { "demo/dependency", lazy = true, config = track("dependency") },
    { "demo/command", cmd = "Demo", deps = { "dependency" }, config = track("command") },
    { "demo/event", event = { "User Ready", "InsertEnter" }, config = track("event") },
    {
        "demo/key",
        keys = {
            {
                "gz",
                function()
                    vim.g.key = true
                end,
            },
        },
        config = track("key"),
    },
    { "demo/skipped", cond = false },
})

assert(#requested == 5 and requested[1].src == "https://github.com/demo/eager")
assert(vim.deep_equal(order, { "eager" }), "only eager plugins load at startup")

vim.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b", "c" })
vim.cmd("2,3Demo! one two")
assert(vim.deep_equal(vim.g.demo, { "one two", true, 2, 3 }), vim.inspect(vim.g.demo))
assert(vim.deep_equal(order, { "eager", "dependency", "command" }))

vim.api.nvim_exec_autocmds("User", { pattern = "Other" })
pack.load("skipped")
assert(#order == 3, "patterns filter events and discarded plugins never load")
vim.api.nvim_exec_autocmds("User", { pattern = "Ready" })
vim.api.nvim_exec_autocmds("InsertEnter", {})
assert(#order == 4 and order[4] == "event", "each plugin loads once")

vim.api.nvim_feedkeys("gz", "x", false)
assert(vim.g.key and order[5] == "key")

-- Un plugin roto o ausente avisa y no impide cargar los demás.
fixture("broken", {})
fixture("healthy", {})
local warnings = {}
vim.notify = function(message, level)
    assert(level == vim.log.levels.WARN)
    warnings[#warnings + 1] = message
end
local lockfile, stdpath = root .. "/nvim-pack-lock.json", vim.fn.stdpath
vim.fn.writefile({ '{ "missing": "revisión fijada" }' }, lockfile)
vim.fn.stdpath = function(name)
    return name == "config" and root or stdpath(name)
end
vim.pack.add = function()
    vim.fn.writefile({ "{}" }, lockfile)
    error("sin red")
end
order = {}
pack.add({
    {
        "demo/broken",
        config = function()
            error("config rota")
        end,
    },
    { "demo/healthy", config = track("healthy") },
    { "demo/missing", event = "User Missing", config = track("missing") },
})
vim.api.nvim_exec_autocmds("User", { pattern = "Missing" })
assert(vim.deep_equal(order, { "healthy" }), "the remaining plugins still load")
assert(#warnings == 3, vim.inspect(warnings))
assert(vim.fn.readfile(lockfile)[1]:find("revisión fijada", 1, true), "a failed download keeps the pinned revisions")
assert(warnings[1]:find("sin red", 1, true) and warnings[3]:find("missing.*no está instalado"))

vim.fn.delete(root, "rf")
print("pack loader checks passed")
