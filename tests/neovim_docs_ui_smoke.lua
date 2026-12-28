local api = vim.api
local uv = vim.uv
assert(vim.env.NVIM_APPNAME == "nvim-docs")
assert(package.loaded.lazy == nil and package.loaded.base46 == nil)
assert(vim.g.colors_name == "docs-toby")
assert(api.nvim_get_hl(0, { name = "Normal" }).bg == 0x0A110A)
assert(vim.fn.exists(":Oil") == 2)
assert(vim.fn.executable("rg") == 1)
assert(package.loaded["blink.cmp"], "The portable bundle must load Blink")
assert(require("blink.cmp.config").fuzzy.implementation == "lua")
assert(not vim.lsp.is_enabled("markdown_oxide") and not vim.lsp.is_enabled("tinymist"))
local snacks = require("snacks")
assert(snacks.config.picker.enabled and snacks.config.dashboard.enabled)
assert(not snacks.config.explorer.enabled and not snacks.config.image.enabled)

local dashboard = snacks.dashboard.open()
assert(vim.bo[dashboard.buf].filetype == "snacks_dashboard")
assert(table.concat(api.nvim_buf_get_lines(dashboard.buf, 0, -1, false), "\n"):find("Buscar texto", 1, true))

local root = assert(uv.fs_mkdtemp(vim.fn.tempname() .. "-notas-XXXXXX"))
local path = vim.fs.joinpath(root, "mi nota.md")
assert(vim.fn.writefile({ "# Un hallazgo", "prueba de documentación" }, path) == 0)
local expected_name = vim.fs.normalize(path)
uv.chdir(root)

vim.cmd.Oil({ args = { root } })
assert(vim.wait(2000, function()
    return vim.bo.filetype == "oil"
        and table.concat(api.nvim_buf_get_lines(0, 0, -1, false), "\n"):find("mi nota.md", 1, true) ~= nil
end))

local maps = { "ff", "fw", "fb", "fo", "fz", "th" }
for _, keys in ipairs(maps) do
    assert(type(vim.fn.maparg("<Space>" .. keys, "n", false, true).callback) == "function", keys)
end
local files = assert(vim.fn.maparg("<Space>ff", "n", false, true).callback())
assert(vim.wait(3000, function()
    return not files:is_active() and files.list.items[1] and files.list.items[1].file == "mi nota.md"
end))
files:close()

local grep = snacks.picker.grep({ cwd = root, search = "documentación" })
assert(vim.wait(3000, function()
    local item = grep.list.items[1]
    return not grep:is_active()
        and item
        and item.pos[1] == 2
        and vim.fs.normalize(vim.fs.joinpath(root, item.file)) == expected_name
end))
grep:close()
print("Docs dashboard, Oil, files, grep and Toby passed")
