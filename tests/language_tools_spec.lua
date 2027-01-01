vim.opt.rtp:prepend(vim.fn.getcwd())
local registry = require("utils.language_registry")
local languages = require("configs.languages")
local tools = require("utils.language_tools")

local function find(records, profile, role, id, filetype)
    return vim.iter(records):find(function(record)
        return record.profile == profile and record.role == role and record.id == id and record.filetype == filetype
    end)
end

local records = registry.inventory()
assert(find(records, "base", "lsp", "lua_ls", "lua").package == "lua-language-server")
assert(find(records, "markdown", "format", "dprint", "markdown").enabled)
assert(find(records, "python", "lint", "ruff", "python").package == "ruff")
assert(not find(records, "javascript", "format", "prettier", "jsonc").enabled)
assert(not find(records, "javascript", "lint", "oxlint", "jsonc"))
assert(not find(records, "html", "lsp", "html", "xhtml"))
assert(find(records, "html", "format", "prettier", "xhtml"))
assert(find(records, "rust", "lsp", "rust_analyzer", "rust").owner == "rustaceanvim")
assert(find(records, "python", "dap", "debugpy", "python").bin == "debugpy-adapter")
assert(find(records, "base", "lsp", "copilot", "yaml").package == "copilot-language-server")

languages.go = true
languages.configs.go = {
    filetypes = { "go" },
    lsp = {
        {
            id = "gopls",
            package = "gopls",
            bin = "gopls",
            options = {
                settings = { gopls = { hints = { assignVariableTypes = true } } },
            },
        },
    },
    format = { { id = "gofmt", bin = "gofmt" } },
}
records = registry.inventory()
assert(find(records, "go", "lsp", "gopls", "go").options.settings.gopls.hints.assignVariableTypes)
assert(find(records, "go", "format", "gofmt", "go").package == nil)
assert(find(records, "markdown", "lsp", "markdown_oxide", "markdown").enabled)

local root = vim.uv.fs_mkdtemp(vim.fn.tempname() .. "-tools-XXXXXX")
local project, trusted = root .. "/project", root .. "/project-sibling"
local function executable(dir, name)
    vim.fn.mkdir(dir, "p")
    local path = dir .. "/" .. name
    vim.fn.writefile({ "#!/bin/sh", "exit 0" }, path)
    assert(vim.uv.fs_chmod(path, 493))
    return path
end

local bin = "egm-fixture-bin"
local good = executable(trusted, bin)
local shadow = executable(project, bin)
local path = vim.env.PATH
vim.env.PATH = project .. ":" .. trusted .. ":" .. path
local override = { id = bin, bin = bin, executable = good }
local implicit = { id = bin, bin = bin }
local command, reason = tools.command(implicit, project)
assert(not command and reason:find("dentro del proyecto", 1, true))
assert(tools.command(override, project) == good)
override.executable = "relative"
assert(not tools.command(override, project))
local link = root .. "/symlink-bin"
vim.fn.mkdir(link, "p")
assert(vim.uv.fs_symlink(shadow, link .. "/" .. bin))
vim.env.PATH = link .. ":" .. trusted .. ":" .. path
assert(not tools.command(implicit, project))
vim.env.PATH = trusted .. ":" .. path
assert(tools.command(implicit, project) == good)
local gofmt = executable(trusted, "gofmt")
package.preload["conform.formatters.gofmt"] = function()
    return { command = "gofmt" }
end
assert(tools.command({ id = "gofmt", role = "format" }, project) == gofmt)
local gopls = executable(trusted, "gopls")
vim.lsp.config("gopls", { cmd = { "gopls" } })
assert(tools.command({ id = "gopls", role = "lsp" }, project) == gopls)
local virtual_env = vim.env.VIRTUAL_ENV
vim.env.VIRTUAL_ENV = project .. "/.venv"
local bundled = executable(project .. "/.venv/bin", bin)
vim.env.PATH = project .. "/.venv/bin:" .. trusted .. ":" .. path
assert(
    tools.command(implicit, project) == vim.uv.fs_realpath(good),
    "the project environment must not hide trusted tools"
)
assert(vim.env.PATH:find(project .. "/.venv/bin:", 1, true) == 1, "the lookup restores PATH")
vim.env.PATH = project .. "/.venv/bin:" .. path
assert(tools.resolve(implicit) == vim.uv.fs_realpath(bundled))
assert(not tools.command(implicit, project))
vim.env.VIRTUAL_ENV = virtual_env
vim.env.PATH = path

local receipts = {
    ["1.0"] = { bin = { ruff = "package/ruff.exe" } },
    ["2.0"] = { bin = { ["ruff.cmd"] = "package/ruff.exe" } },
}
for schema, receipt in pairs(receipts) do
    assert(tools.receipt_link({
        get_schema_version = function()
            return schema
        end,
        get_links = function()
            return receipt
        end,
    }, "ruff") == "package/ruff.exe")
end
assert(not tools.receipt_link(nil, "ruff"))
assert(not tools.receipt_link({
    get_schema_version = function()
        return "2.0"
    end,
    get_links = function()
        return { bin = { ruff = "wrong-key.exe" } }
    end,
}, "ruff"))
assert(not tools.receipt_link({
    get_schema_version = function()
        return "1.1"
    end,
    get_links = function()
        return { bin = { ruff = "package/ruff.exe" } }
    end,
}, "ruff"))
assert(tools.receipt_link({
    schema_version = "1.0",
    links = { bin = { ruff = "package/ruff.exe" } },
}, "ruff") == "package/ruff.exe")
assert(tools.receipt_link({
    schema_version = "2.0",
    links = { bin = { ["ruff.cmd"] = "package/ruff.exe" } },
}, "ruff") == "package/ruff.exe")
assert(not tools.receipt_link({
    schema_version = "1.1",
    links = { bin = { ruff = "package/ruff.exe" } },
}, "ruff"))
-- Windows simulation ------------------------------------------------------
local win_root = vim.uv.fs_mkdtemp(vim.fn.tempname() .. "-win-XXXXXX")
local workspace = win_root .. "/project"
vim.fn.mkdir(workspace, "p")

local function write_file(target, lines)
    vim.fn.mkdir(vim.fs.dirname(target), "p")
    vim.fn.writefile(lines, target)
    return target
end

local function script(target, body)
    write_file(target, { "#!/bin/sh", body })
    assert(vim.uv.fs_chmod(target, 493))
    return target
end

local hits, package_receipts, installed = {}, {}, {}
local registry_error, receipt_error, lookups = nil, nil, 0
package.loaded["mason-registry"] = {
    get_package = function(name)
        lookups = lookups + 1
        if registry_error then
            error(registry_error)
        end
        return {
            get_install_path = function()
                return win_root .. "/mason/packages/" .. name
            end,
            get_receipt = function()
                if receipt_error then
                    error(receipt_error)
                end
                return {
                    or_else = function()
                        return package_receipts[name]
                    end,
                }
            end,
        }
    end,
    is_installed = function(name)
        if registry_error then
            error(registry_error)
        end
        return installed[name] == true or vim.fn.isdirectory(win_root .. "/mason/packages/" .. name) == 1
    end,
}

local function reset()
    hits, package_receipts, installed = {}, {}, {}
    registry_error, receipt_error = nil, nil
end

local old_has, old_stdpath, old_exepath = vim.fn.has, vim.fn.stdpath, vim.fn.exepath
vim.fn.has = function(name)
    return name == "win32" and 1 or old_has(name)
end
vim.fn.stdpath = function(name)
    return name == "data" and win_root or old_stdpath(name)
end
local implicit_windows_cwd = vim.env.NoDefaultCurrentDirectoryInExePath
vim.fn.exepath = function(name)
    assert(vim.env.NoDefaultCurrentDirectoryInExePath == "1", "the PATH lookup must ignore the current directory")
    return hits[name] or ""
end

assert(not vim.iter(registry.inventory()):any(function(record)
    return record.role == "dap"
end), "nvim-dap is not loaded on Windows")

-- The native Windows Mason route keeps working.
local shim_dir = win_root .. "/mason/bin"
local package_dir = win_root .. "/mason/packages/ruff"
local wrapper = script(shim_dir .. "/ruff.cmd", "exit 0")
local native = script(package_dir .. "/ruff.exe", "exit 0")
local windows_tool = { id = "ruff", bin = "ruff", package = "ruff" }
local bin_link = "ruff.exe"
hits = { ruff = wrapper }
package_receipts.ruff = {
    get_schema_version = function()
        return "2.0"
    end,
    get_links = function()
        return { bin = { ["ruff.cmd"] = bin_link } }
    end,
}
assert(tools.command(windows_tool, workspace) == native)
assert(vim.env.NoDefaultCurrentDirectoryInExePath == implicit_windows_cwd)
local outside = script(win_root .. "/mason/packages/elsewhere.exe", "exit 0")
bin_link = "../elsewhere.exe"
assert(not tools.command(windows_tool, workspace), outside)
bin_link = "ruff.exe"
receipt_error = "malformed JSON"
assert(not tools.command(windows_tool, workspace))
receipt_error = nil
local typstyle = script(shim_dir .. "/typstyle.cmd", "exit 0")
hits = { typstyle = typstyle }
local old_lookups = lookups
assert(not tools.command({ id = "typstyle", bin = "typstyle", package = "typstyle" }, workspace))
assert(lookups == old_lookups)

-- Windows web command contract -------------------------------------------
local mapping = tools.windows_web
assert(mapping.html.package == "html-lsp" and mapping.html.npm == "vscode-langservers-extracted")
assert(mapping.html.command == "vscode-html-language-server")
assert(mapping.cssls.package == "css-lsp" and mapping.cssls.npm == "vscode-langservers-extracted")
assert(mapping.cssls.command == "vscode-css-language-server")
assert(mapping.vtsls.package == "vtsls" and mapping.vtsls.npm == "@vtsls/language-server")
assert(mapping.vtsls.command == "vtsls")
assert(mapping.prettier.package == "prettier" and mapping.prettier.npm == "prettier")
assert(mapping.prettier.command == "prettier")
assert(mapping.oxlint.package == "oxlint" and mapping.oxlint.npm == "oxlint")
assert(mapping.oxlint.command == "oxlint")

local function web_tool(id, extra)
    local spec = mapping[id]
    local tool = { id = id, package = spec.package, bin = spec.command, role = "lsp" }
    for key, value in pairs(extra or {}) do
        tool[key] = value
    end
    return tool
end

local function mason_package(name, npm, manifest, entry_rel, command)
    local dir = win_root .. "/mason/packages/" .. name
    local npm_dir = dir .. "/node_modules/" .. npm
    write_file(npm_dir .. "/package.json", { manifest })
    write_file(npm_dir .. "/" .. entry_rel, { "// " .. command })
    write_file(dir .. "/node_modules/.bin/" .. command .. ".cmd", { "@echo off" })
    return dir
end

local executed = win_root .. "/wrapper-executed"
local node = script(win_root .. "/node.exe", "exit 0")
local npm = script(win_root .. "/npm.cmd", "exit 0")

local function web_wrapper(command)
    return script(shim_dir .. "/" .. command .. ".cmd", ("touch '%s'"):format(executed))
end

local function install_receipt(package, schema, links, name)
    local json = vim.json.encode({ name = name, schema_version = schema, links = { bin = links } })
    write_file(win_root .. "/mason/packages/" .. package .. "/mason-receipt.json", { json })
end

-- The Mason npm wrapper with a valid receipt, manifest and entry.
reset()
mason_package(
    "prettier",
    "prettier",
    '{"name":"prettier","version":"3.10.1","bin":"bin/prettier.cjs"}',
    "bin/prettier.cjs",
    "prettier"
)
install_receipt("prettier", "2.0", { ["prettier.cmd"] = "node_modules/.bin/prettier.cmd" }, "prettier")
hits = { prettier = web_wrapper("prettier"), ["node.exe"] = node }
local resolved, message, status, entry = tools.command(web_tool("prettier"), workspace)
assert(status == nil, tostring(message))
assert(resolved == vim.uv.fs_realpath(node), tostring(resolved))
assert(entry == vim.uv.fs_realpath(win_root .. "/mason/packages/prettier/node_modules/prettier/bin/prettier.cjs"))
assert(not vim.uv.fs_stat(executed), "the Mason wrapper must never be executed")
assert(hits.npm == nil, "npm is only required for provisioning")

-- Schema 1.0 registers the bare command.
reset()
mason_package("prettier", "prettier", '{"name":"prettier","bin":"bin/prettier.cjs"}', "bin/prettier.cjs", "prettier")
install_receipt("prettier", "1.0", { prettier = "node_modules/.bin/prettier.cmd" }, "prettier")
hits = { prettier = web_wrapper("prettier"), ["node.exe"] = node }
resolved, message, status, entry = tools.command(web_tool("prettier"), workspace)
assert(status == nil, tostring(message))
assert(entry == vim.uv.fs_realpath(win_root .. "/mason/packages/prettier/node_modules/prettier/bin/prettier.cjs"))

-- Unsupported receipt schemas are rejected.
for _, schema in ipairs({ "1.1", "2.1", "3.0" }) do
    reset()
    mason_package(
        "prettier",
        "prettier",
        '{"name":"prettier","bin":"bin/prettier.cjs"}',
        "bin/prettier.cjs",
        "prettier"
    )
    install_receipt("prettier", schema, { ["prettier.cmd"] = "node_modules/.bin/prettier.cmd" }, "prettier")
    hits = { prettier = web_wrapper("prettier"), ["node.exe"] = node }
    local path_result, reason, state = tools.command(web_tool("prettier"), workspace)
    assert(path_result == nil and state == "unavailable", tostring(reason))
    assert(reason:find(schema, 1, true), tostring(reason))
end

-- The registered link is normalized and must stay inside the Mason package.
reset()
mason_package("prettier", "prettier", '{"name":"prettier","bin":"bin/prettier.cjs"}', "bin/prettier.cjs", "prettier")
install_receipt("prettier", "2.0", { ["prettier.cmd"] = "node_modules\\.bin\\prettier.cmd" }, "prettier")
hits = { prettier = web_wrapper("prettier"), ["node.exe"] = node }
resolved, message, status, entry = tools.command(web_tool("prettier"), workspace)
assert(status == nil, tostring(message))
assert(entry ~= nil)

reset()
mason_package("prettier", "prettier", '{"name":"prettier","bin":"bin/prettier.cjs"}', "bin/prettier.cjs", "prettier")
install_receipt("prettier", "2.0", { ["prettier.cmd"] = "bin/prettier.cmd" }, "prettier")
hits = { prettier = web_wrapper("prettier"), ["node.exe"] = node }
local path_result, reason, state = tools.command(web_tool("prettier"), workspace)
assert(path_result == nil and state == "unavailable", tostring(reason))

-- The receipt is read from the local package directory when the registry is cold.
reset()
mason_package("prettier", "prettier", '{"name":"prettier","bin":"bin/prettier.cjs"}', "bin/prettier.cjs", "prettier")
write_file(win_root .. "/mason/packages/prettier/mason-receipt.json", {
    '{"name":"prettier","schema_version":"2.0","links":{"bin":{"prettier.cmd":"node_modules/.bin/prettier.cmd"}}}',
})
registry_error = "the registry is not refreshed"
hits = { prettier = web_wrapper("prettier"), ["node.exe"] = node }
resolved, message, status, entry = tools.command(web_tool("prettier"), workspace)
assert(status == nil, tostring(message))
assert(entry ~= nil)

-- The npm manifest identity and the command map.
reset()
mason_package(
    "html-lsp",
    "vscode-langservers-extracted",
    '{"name":"vscode-langservers-extracted","bin":{"vscode-html-language-server":"out/node/htmlLanguageServer.js"}}',
    "out/node/htmlLanguageServer.js",
    "vscode-html-language-server"
)
install_receipt(
    "html-lsp",
    "2.0",
    { ["vscode-html-language-server.cmd"] = "node_modules/.bin/vscode-html-language-server.cmd" },
    "html-lsp"
)
hits = { ["vscode-html-language-server"] = web_wrapper("vscode-html-language-server"), ["node.exe"] = node }
resolved, message, status, entry = tools.command(web_tool("html"), workspace)
assert(status == nil, tostring(message))
assert(
    entry
        == vim.uv.fs_realpath(
            win_root
                .. "/mason/packages/html-lsp/node_modules/vscode-langservers-extracted/out/node/htmlLanguageServer.js"
        )
)

reset()
mason_package(
    "html-lsp",
    "vscode-langservers-extracted",
    '{"name":"wrong-package","bin":{"vscode-html-language-server":"out/node/htmlLanguageServer.js"}}',
    "out/node/htmlLanguageServer.js",
    "vscode-html-language-server"
)
install_receipt(
    "html-lsp",
    "2.0",
    { ["vscode-html-language-server.cmd"] = "node_modules/.bin/vscode-html-language-server.cmd" },
    "html-lsp"
)
hits = { ["vscode-html-language-server"] = web_wrapper("vscode-html-language-server"), ["node.exe"] = node }
path_result, reason, state = tools.command(web_tool("html"), workspace)
assert(path_result == nil and state == "unavailable", tostring(reason))

-- A string bin is only accepted for the unscoped package name.
reset()
mason_package(
    "vtsls",
    "@vtsls/language-server",
    '{"name":"@vtsls/language-server","bin":"out/node/main.js"}',
    "out/node/main.js",
    "vtsls"
)
install_receipt("vtsls", "2.0", { ["vtsls.cmd"] = "node_modules/.bin/vtsls.cmd" }, "vtsls")
hits = { vtsls = web_wrapper("vtsls"), ["node.exe"] = node }
path_result, reason, state = tools.command(web_tool("vtsls"), workspace)
assert(path_result == nil and state == "unavailable", tostring(reason))

reset()
mason_package(
    "vtsls",
    "@vtsls/language-server",
    '{"name":"@vtsls/language-server","bin":{"vtsls":"out/node/main.js"}}',
    "out/node/main.js",
    "vtsls"
)
install_receipt("vtsls", "2.0", { ["vtsls.cmd"] = "node_modules/.bin/vtsls.cmd" }, "vtsls")
hits = { vtsls = web_wrapper("vtsls"), ["node.exe"] = node }
resolved, message, status, entry = tools.command(web_tool("vtsls"), workspace)
assert(status == nil, tostring(message))
assert(
    entry
        == vim.uv.fs_realpath(win_root .. "/mason/packages/vtsls/node_modules/@vtsls/language-server/out/node/main.js")
)

-- The Node entry stays inside the npm package.
reset()
mason_package("prettier", "prettier", '{"name":"prettier","bin":"../../escaped.cjs"}', "bin/prettier.cjs", "prettier")
write_file(win_root .. "/mason/packages/prettier/escaped.cjs", { "// escaped" })
install_receipt("prettier", "2.0", { ["prettier.cmd"] = "node_modules/.bin/prettier.cmd" }, "prettier")
hits = { prettier = web_wrapper("prettier"), ["node.exe"] = node }
path_result, reason, state = tools.command(web_tool("prettier"), workspace)
assert(path_result == nil and state == "unavailable", tostring(reason))

-- Node is validated before the wrapper metadata.
reset()
mason_package("prettier", "prettier", '{"name":"prettier","bin":"bin/prettier.cjs"}', "bin/prettier.cjs", "prettier")
install_receipt("prettier", "2.0", { ["prettier.cmd"] = "wrong/link.cmd" }, "prettier")
hits = { prettier = web_wrapper("prettier") }
path_result, reason, state = tools.command(web_tool("prettier"), workspace)
assert(path_result == nil and state == "external", tostring(reason))

reset()
mason_package("prettier", "prettier", '{"name":"prettier","bin":"bin/prettier.cjs"}', "bin/prettier.cjs", "prettier")
install_receipt("prettier", "2.0", { ["prettier.cmd"] = "node_modules/.bin/prettier.cmd" }, "prettier")
hits = { prettier = web_wrapper("prettier"), ["node.exe"] = script(workspace .. "/node.exe", "exit 0") }
path_result, reason, state = tools.command(web_tool("prettier"), workspace)
assert(path_result == nil and state == "external", tostring(reason))

-- Only the Mason wrapper is accepted as the npm shim.
reset()
hits = { prettier = script(win_root .. "/other/prettier.cmd", "exit 0"), ["node.exe"] = node }
path_result, reason, state = tools.command(web_tool("prettier"), workspace)
assert(path_result == nil and state == "unavailable", tostring(reason))

-- A native candidate on PATH launches directly.
reset()
local native_prettier = script(win_root .. "/native/prettier.exe", "exit 0")
hits = { prettier = native_prettier }
resolved, message, status, entry = tools.command(web_tool("prettier"), workspace)
assert(status == nil and entry == nil, tostring(message))
assert(resolved == vim.uv.fs_realpath(native_prettier))

-- A rejected native candidate stops the search.
reset()
hits = { prettier = script(workspace .. "/prettier.exe", "exit 0") }
path_result, reason, state = tools.command(web_tool("prettier"), workspace)
assert(path_result == nil and state == "unavailable", tostring(reason))

-- An explicit Node entry takes precedence over Mason.
reset()
local external_entry = write_file(win_root .. "/external/prettier.cjs", { "// prettier" })
local original_realpath = vim.uv.fs_realpath
vim.uv.fs_realpath = function(path)
    return original_realpath((path:gsub("^C:/", win_root .. "/")))
end
hits = { prettier = web_wrapper("prettier"), ["node.exe"] = node }
resolved, message, status, entry =
    tools.command(web_tool("prettier", { node_entry = "C:/external/prettier.cjs" }), workspace)
assert(status == nil, tostring(message))
assert(resolved == vim.uv.fs_realpath(node))
assert(entry == vim.uv.fs_realpath(external_entry))

-- Invalid explicit entries report the configured path.
write_file(win_root .. "/external/prettier.cmd", { "@echo off" })
write_file(workspace .. "/prettier.cjs", { "// inside" })
local invalid_entries = {
    relative = "prettier.cjs",
    missing = "C:/external/missing.cjs",
    shim = "C:/external/prettier.cmd",
    inside = "C:/project/prettier.cjs",
}
for name, candidate in pairs(invalid_entries) do
    reset()
    hits = { prettier = web_wrapper("prettier"), ["node.exe"] = node }
    path_result, reason, state = tools.command(web_tool("prettier", { node_entry = candidate }), workspace)
    assert(path_result == nil and state == "external", name .. ": " .. tostring(reason))
end

-- An explicit native executable takes precedence over Mason.
reset()
local external_native = script(win_root .. "/external/prettier.exe", "exit 0")
hits = { prettier = web_wrapper("prettier"), ["node.exe"] = node }
resolved, message, status, entry =
    tools.command(web_tool("prettier", { executable = "C:/external/prettier.exe" }), workspace)
assert(status == nil and entry == nil, tostring(message))
assert(resolved == vim.uv.fs_realpath(external_native))

-- Conflicting explicit choices are rejected.
reset()
hits = { prettier = web_wrapper("prettier"), ["node.exe"] = node }
path_result, reason, state = tools.command(
    web_tool("prettier", {
        node_entry = "C:/external/prettier.cjs",
        executable = "C:/external/prettier.exe",
    }),
    workspace
)
assert(path_result == nil and state == "external", tostring(reason))

reset()
hits = { prettier = web_wrapper("prettier"), ["node.exe"] = node }
path_result, reason, state = tools.command(web_tool("prettier", { override_conflict = true }), workspace)
assert(path_result == nil and state == "external", tostring(reason))

-- An absent tool checks Node, the local package state and npm.
reset()
hits = {}
path_result, reason, state = tools.command(web_tool("oxlint"), workspace)
assert(path_result == nil and state == "external", tostring(reason))

reset()
hits = { ["node.exe"] = node }
registry_error = "the local state lookup failed"
path_result, reason, state = tools.command(web_tool("oxlint"), workspace)
assert(path_result == nil and state == "unavailable", tostring(reason))
assert(reason:find("the local state lookup failed", 1, true), tostring(reason))

reset()
hits = { ["node.exe"] = node }
installed.oxlint = true
path_result, reason, state = tools.command(web_tool("oxlint"), workspace)
assert(path_result == nil and state == "unavailable", tostring(reason))

reset()
hits = { ["node.exe"] = node }
path_result, reason, state = tools.command(web_tool("oxlint"), workspace)
assert(path_result == nil and state == "external", tostring(reason))
assert(reason:find("npm", 1, true), tostring(reason))

reset()
hits = { ["node.exe"] = node, npm = npm }
path_result, reason, state = tools.command(web_tool("oxlint"), workspace)
assert(path_result == nil and state == "missing", tostring(reason))

reset()
hits = { ["node.exe"] = node, npm = script(workspace .. "/npm.cmd", "exit 0") }
path_result, reason, state = tools.command(web_tool("oxlint"), workspace)
assert(path_result == nil and state == "external", tostring(reason))

-- An installed package without a usable command reports a repair action.
reset()
mason_package("prettier", "prettier", '{"name":"prettier","bin":"bin/prettier.cjs"}', "bin/prettier.cjs", "prettier")
hits = { ["node.exe"] = node, npm = npm }
path_result, reason, state = tools.command(web_tool("prettier"), workspace)
assert(path_result == nil and state == "unavailable", tostring(reason))

vim.uv.fs_realpath = original_realpath
vim.fn.has, vim.fn.stdpath, vim.fn.exepath = old_has, old_stdpath, old_exepath
vim.fn.delete(root, "rf")
vim.fn.delete(win_root, "rf")
print("Language registry, launch trust, receipt schema and Windows web command checks passed.")
