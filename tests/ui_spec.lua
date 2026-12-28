vim.opt.rtp:prepend(vim.fn.getcwd())
local api = vim.api
local root = vim.fn.tempname()
vim.env.XDG_DATA_HOME = root
local data = vim.fn.stdpath("data")
vim.fn.mkdir(data, "p")
local theme_file = vim.fs.joinpath(data, "theme.txt")

package.loaded["mini.icons"] = {
    get = function()
        return "*", "Special"
    end,
}
local open_pickers = {}
_G.Snacks = {
    picker = {
        get = function()
            return open_pickers
        end,
    },
}

vim.fn.writefile({ "tema-inexistente" }, theme_file)
require("ui").setup()
assert(vim.g.colors_name == "toby", "an unknown saved theme falls back to toby")
assert(api.nvim_get_hl(0, { name = "Normal" }).bg == 0x0A110A)

open_pickers = { {} }
vim.cmd.colorscheme("habamax")
assert(vim.fn.readfile(theme_file)[1] == "tema-inexistente", "previews are not saved")
open_pickers = {}
vim.cmd.colorscheme("habamax")
assert(vim.fn.readfile(theme_file)[1] == "habamax", "the chosen theme is saved")
vim.cmd.colorscheme("default")
vim.fn.writefile({ "habamax" }, theme_file)
require("ui").setup()
assert(vim.g.colors_name == "habamax", "the saved theme is restored")

local function statusline()
    return api.nvim_eval_statusline(vim.o.statusline, { maxwidth = 120 }).str
end
local function tabline()
    return api.nvim_eval_statusline(vim.o.tabline, { use_tabline = true, maxwidth = vim.o.columns }).str
end

vim.cmd.edit(vim.fn.fnameescape(root .. "/100%.lua"))
local first = api.nvim_get_current_buf()
assert(statusline():match("^ [▀▄█]+ \u{e0b6}NORMAL\u{e0b4}  %* 100%%%.lua%s+Ln 0, Col 1 $"), statusline())

vim.b.gitsigns_status_dict = { head = "main", added = 2, changed = 0, removed = 1 }
local get_clients = vim.lsp.get_clients
vim.lsp.get_clients = function()
    return { { name = "lua_ls" } }
end
vim.diagnostic.set(api.nvim_create_namespace("ui_spec"), first, {
    { lnum = 0, col = 0, message = "error", severity = vim.diagnostic.severity.ERROR },
})
vim.bo.modified = true
local status = statusline()
for _, text in ipairs({ "100%.lua ●", "main +2 -1", "E:1", "lua_ls" }) do
    assert(status:find(text, 1, true), text .. " in " .. status)
end
assert(not status:find("~", 1, true), "unchanged counters are hidden")
vim.lsp.get_clients = get_clients

api.nvim_exec_autocmds("LspProgress", {
    pattern = "report",
    data = { client_id = 1, params = { token = "t", value = { kind = "report", title = "Index", percentage = 40 } } },
})
assert(statusline():find("40%(1)", 1, true), statusline())
api.nvim_exec_autocmds("LspProgress", {
    pattern = "end",
    data = { client_id = 1, params = { token = "t", value = { kind = "end", title = "Index" } } },
})
assert(not statusline():find("40%", 1, true), "finished progress disappears")

vim.o.columns = 120
vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(("\n"):rep(10), "\n"))
vim.cmd.colorscheme("halo")
assert(statusline():find("\u{f0498} " .. ("▄"):rep(10), 1, true), statusline())
vim.cmd.colorscheme("toby")
local function dog()
    local before, after = statusline():match("([·]*)\u{f0a44}([·]*) \u{f00b9}")
    return #before / #"·", #after / #"·"
end
assert(vim.deep_equal({ dog() }, { 0, 9 }), "the dog starts at the first line")
vim.cmd("normal! G")
assert(vim.deep_equal({ dog() }, { 9, 0 }), "the dog reaches the bone at the last line")
vim.o.columns = 80
assert(not statusline():find("\u{f0a44}", 1, true), "narrow windows hide the track")

local pixel = require("ui.pixel")
local red, blue = "#FF0000", "#0000FF"
local drawing = pixel.lines({ "rrr..", "rb..r" }, { r = red, b = blue })
assert(#drawing == 1 and vim.iter(drawing[1])
    :map(function(part)
        return part[1]
    end)
    :join("|") == "█|▀|▀| |▄")
local function colors(index)
    return api.nvim_get_hl(0, { name = drawing[1][index].hl })
end
assert(colors(2).fg == 0xFF0000 and colors(2).bg == 0x0000FF)
vim.cmd.colorscheme("default")
assert(colors(2).bg == 0x0000FF and not colors(3).bg, "the drawings survive a theme change")

for _, name in ipairs({ "toby", "halo" }) do
    local art = require("themes")[name].art
    for kind, size in pairs({ sprite = { 26, 24 }, emblem = { 8, 2 } }) do
        assert(#art[kind] == size[2], name .. " " .. kind)
        for _, row in ipairs(art[kind]) do
            assert(#row == size[1], name .. " " .. row)
            for key in row:gmatch("[^.]") do
                assert(art.colors[key], name .. " has no color for " .. key)
            end
        end
    end
end
vim.cmd.colorscheme("toby")

vim.o.hidden = true
vim.cmd.edit(root .. "/uno/init.lua")
vim.cmd.edit(root .. "/dos/init.lua")
api.nvim_create_buf(false, true)
assert(tabline():match("^ %* 100%%%.lua ●  %* uno/init%.lua  %* dos/init%.lua "), tabline())

local order = {}
vim.cmd.buffer(first)
repeat
    order[#order + 1] = vim.fs.basename(api.nvim_buf_get_name(0))
    vim.cmd.bnext()
until api.nvim_get_current_buf() == first
assert(vim.deep_equal(order, { "100%.lua", "init.lua", "init.lua" }), "the visual order matches :bnext")

local tab = require("ui.tabline")
tab.click(first + 1, 1, "r")
assert(api.nvim_get_current_buf() == first, "only the left button switches")
tab.click(first + 1, 1, "l")
assert(api.nvim_get_current_buf() == first + 1)

vim.o.columns = 24
assert(tabline():match("^‹  %* uno/init%.lua%s+›"), tabline())
vim.o.columns = 80
vim.cmd.tabnew()
assert(tabline():match("Sin nombre%s+1  2 $"), tabline())

local function range(...)
    return { tab.visible_range(...) }
end
assert(vim.deep_equal(range({ 5, 5, 5 }, 2, 15), { 1, 3 }))
assert(vim.deep_equal(range({ 5, 5, 5 }, 2, 10), { 2, 3 }))
assert(vim.deep_equal(range({ 9, 9, 9 }, 3, 4), { 3, 3 }), "the active buffer is always visible")

vim.fn.delete(root, "rf")
print("ui checks passed")
