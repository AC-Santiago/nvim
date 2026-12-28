vim.opt.rtp:prepend(vim.fn.getcwd())
local languages = require("configs.languages")

local function declared(profile, role, id)
    return assert(
        vim.iter(languages.get_config(profile)[role]):find(function(tool)
            return tool.id == id
        end),
        ("%s does not declare %s"):format(profile, id)
    )
end

for profile, servers in pairs({
    base = { "lua_ls" },
    html = { "html" },
    css = { "cssls" },
    javascript = { "vtsls" },
    python = { "ruff", "pyrefly" },
    markdown = { "markdown_oxide" },
}) do
    for _, id in ipairs(servers) do
        assert(next(declared(profile, "lsp", id).options), id .. " lost its settings")
    end
end
declared("sql", "lsp", "sqlls")

-- La ruta segura solo lanza comandos en forma de lista y lspconfig define estos como función.
for profile, id in pairs({ html = "html", css = "cssls" }) do
    local server = declared(profile, "lsp", id)
    assert(vim.deep_equal(server.options.cmd, { server.bin, "--stdio" }))
end

-- Un solo archivo en lua/langs/ declara un lenguaje completo.
local root = vim.uv.fs_realpath(assert(vim.uv.fs_mkdtemp(vim.fn.tempname() .. "-profile-XXXXXX")))
local bin = root .. "/bin/demo-tool"
vim.fn.mkdir(root .. "/lua/langs", "p")
vim.fn.mkdir(root .. "/bin")
vim.fn.writefile({ "#!/bin/sh" }, bin)
assert(vim.uv.fs_chmod(bin, 493))
vim.fn.writefile({
    "return {",
    '    filetypes = { "demo" },',
    '    parsers = { "demo" },',
    '    lsp = { { id = "demo_ls", bin = "demo-tool", options = { cmd = { "demo-tool", "lsp" } } } },',
    '    format = { { id = "demo_fmt", bin = "demo-tool" } },',
    '    lint = { { id = "demo_lint", bin = "demo-tool" } },',
    '    dap = { { id = "demo_dap", package = "demo-dap", bin = "demo-dap" } },',
    '    plugins = { { "demo/demo.nvim", lazy = true } },',
    "}",
}, root .. "/lua/langs/demo.lua")

vim.opt.rtp:append(root)
local separator = vim.fn.has("win32") == 1 and ";" or ":"
vim.env.PATH = root .. "/bin" .. separator .. vim.env.PATH
package.loaded["configs.languages"] = nil
languages = require("configs.languages")
assert(not vim.tbl_contains(languages.active(), "demo"), "a new language stays off until it is enabled")
languages.demo = true

assert(vim.tbl_contains(languages.collect("parsers"), "demo"))
assert(vim.iter(languages.plugins()):any(function(plugin)
    return plugin[1] == "demo/demo.nvim"
end))
local roles = {}
for _, record in ipairs(require("utils.language_registry").inventory()) do
    if record.profile == "demo" and record.enabled then
        roles[record.role] = record.id
    end
end
local windows = vim.fn.has("win32") == 1
local expected = { lsp = "demo_ls", format = "demo_fmt", lint = "demo_lint", dap = not windows and "demo_dap" or nil }
assert(vim.deep_equal(roles, expected))
if not windows then
    assert(vim.tbl_contains(require("configs.lint").events(), "FileType demo"))
    require("utils.language_lsp").refresh()
    assert(vim.lsp.is_enabled("demo_ls") and vim.deep_equal(vim.lsp.config.demo_ls.cmd, { bin, "lsp" }))
end

vim.fn.delete(root, "rf")
print("Language settings are declarative and one file declares a language.")
