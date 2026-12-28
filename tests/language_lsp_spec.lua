vim.opt.rtp:prepend(vim.fn.getcwd())
local registry = require("utils.language_registry")
local inventory = registry.inventory
local root = vim.uv.fs_mkdtemp(vim.fn.tempname() .. "-lsp-XXXXXX")
local workspace, trusted = root .. "/project", root .. "/paths"
vim.fn.mkdir(workspace, "p")
vim.fn.mkdir(trusted, "p")
vim.fn.writefile({}, workspace .. "/project.marker")
local buffer = vim.api.nvim_get_current_buf()
vim.api.nvim_buf_set_name(buffer, workspace .. "/first.egm")

local command = "egm-lsp-fixture"
local path = trusted .. "/" .. command
vim.fn.writefile({ "#!/bin/sh", "exit 0" }, path)
assert(vim.uv.fs_chmod(path, 493))
local inherited_path = vim.env.PATH
vim.env.PATH = trusted .. ":" .. inherited_path

vim.lsp.config("egm-fixture", {
    cmd = { command, "--server" },
    root_dir = function()
        error("unexpected stock root callback")
    end,
    settings = { fixture = { original = true, override = false } },
})
registry.inventory = function()
    return {
        {
            id = "egm-fixture",
            role = "lsp",
            enabled = true,
            filetype = "egm_ft",
            bin = command,
            options = {
                root_markers = { "project.marker" },
                settings = { fixture = { override = true } },
            },
        },
    }
end

local activated = {}
vim.lsp.enable = function(name)
    activated[#activated + 1] = name
end
local adapter = require("utils.language_lsp")
adapter.refresh()
adapter.refresh()
assert(vim.deep_equal(activated, { "egm-fixture" }))
local configured = vim.lsp.config["egm-fixture"]
assert(vim.deep_equal(configured.cmd, { path, "--server" }))
assert(vim.deep_equal(configured.filetypes, { "egm_ft" }))
assert(configured.settings.fixture.original and configured.settings.fixture.override)
local accepted
configured.root_dir(buffer, function(found)
    accepted = found
end)
assert(accepted == workspace)
vim.fn.writefile({ "#!/bin/sh", "exit 0" }, workspace .. "/" .. command)
assert(vim.uv.fs_chmod(workspace .. "/" .. command, 493))
vim.env.PATH = workspace .. ":" .. vim.env.PATH
configured.root_dir(buffer, function()
    error("workspace executable was accepted")
end)

local tools = require("utils.language_tools")
local original_resolve, original_command = tools.resolve, tools.command
local node = "C:/Trusted Tools/Node/node.exe"
local lsp_entries = {
    html = "C:/Trusted Tools/Web & tools/html.cjs",
    cssls = "C:/Trusted Tools/Web & tools/css.cjs",
    vtsls = "C:/Trusted Tools/Web & tools/ts.cjs",
}
local records = {}
for id in pairs(lsp_entries) do
    vim.lsp.config(id, { cmd = { id, "--stdio" }, root_markers = { "project.marker" } })
    records[#records + 1] = { id = id, role = "lsp", enabled = true, filetype = id, options = {} }
end
registry.inventory = function()
    return records
end
tools.resolve = function(record)
    return node, nil, nil, lsp_entries[record.id]
end
local changed_entry
tools.command = function(record, selected_workspace)
    assert(selected_workspace == workspace)
    return node, nil, nil, changed_entry or lsp_entries[record.id]
end
adapter.refresh()
for id, entry in pairs(lsp_entries) do
    local server = vim.lsp.config[id]
    assert(vim.deep_equal(server.cmd, { node, entry, "--stdio" }), vim.inspect(server.cmd))
    accepted = nil
    server.root_dir(buffer, function(found)
        accepted = found
    end)
    assert(accepted == workspace)
end
changed_entry = "C:/Trusted Tools/Web & tools/different.cjs"
vim.lsp.config.vtsls.root_dir(buffer, function()
    error("changed Node entry was accepted")
end)
tools.resolve, tools.command = original_resolve, original_command

vim.env.PATH = trusted .. ":" .. inherited_path
assert(vim.uv.fs_symlink(path, trusted .. "/lua-language-server"))
registry.inventory = inventory
for _, name in ipairs({ "tinymist", "ruff", "markdown-oxide" }) do
    assert(vim.uv.fs_symlink(path, trusted .. "/" .. name))
end
vim.opt.rtp:append(assert(vim.env.LSPCONFIG_RTP, "Set LSPCONFIG_RTP to the pinned nvim-lspconfig checkout"))
vim.lsp.config("*", {
    capabilities = { workspace = { didChangeWatchedFiles = { dynamicRegistration = false } } },
})
require("configs.lsp")

local function initialized(name)
    local client = { server_capabilities = { semanticTokensProvider = {}, hoverProvider = true } }
    local server = vim.lsp.config[name]
    if type(server.on_init) == "function" then
        server.on_init(client)
    end
    if name == "ruff" then
        server.on_attach(client)
    end
    return client.server_capabilities
end
assert(not initialized("lua_ls").semanticTokensProvider and initialized("tinymist").semanticTokensProvider)
assert(initialized("lua_ls").hoverProvider and not initialized("ruff").hoverProvider)

local function watches_files(name)
    return vim.lsp.config[name].capabilities.workspace.didChangeWatchedFiles.dynamicRegistration
end
assert(watches_files("markdown_oxide") and not watches_files("lua_ls"), "Markdown capabilities must stay isolated")

local library = vim.lsp.config.lua_ls.settings.Lua.workspace.library
assert(vim.tbl_contains(library, "${3rd}/luv/library") and vim.tbl_contains(library, vim.env.VIMRUNTIME .. "/lua"))

local lua_workspace = workspace .. "/nested Lua project"
vim.fn.mkdir(lua_workspace, "p")
vim.api.nvim_buf_set_name(buffer, lua_workspace .. "/main.lua")
local function expect_lua_root(marker)
    local selected
    vim.lsp.config.lua_ls.root_dir(buffer, function(found)
        selected = found
    end)
    assert(selected == lua_workspace, ("Lua LS should use the root with %s, got %s"):format(marker, tostring(selected)))
end

vim.fn.writefile({ "{}" }, workspace .. "/.luarc.json")
vim.fn.writefile({ "{}" }, lua_workspace .. "/.luarc.jsonc")
expect_lua_root(".luarc.jsonc")
vim.fn.delete(workspace .. "/.luarc.json")
vim.fn.delete(lua_workspace .. "/.luarc.jsonc")
vim.fn.writefile({}, workspace .. "/.luacheckrc")
vim.fn.writefile({}, lua_workspace .. "/.stylua.toml")
expect_lua_root(".stylua.toml")

vim.env.PATH = inherited_path
vim.fn.delete(root, "rf")
print("LSP ownership, settings, capabilities, Lua roots and launch-time trust checks passed.")
