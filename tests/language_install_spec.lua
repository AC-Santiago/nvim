vim.opt.rtp:prepend(vim.fn.getcwd())
local registry = require("utils.language_registry")
local tools = require("utils.language_tools")
local actual_inventory = registry.inventory
local kinds = {
    { id = "ruff", role = "lint", bin = "ruff", enabled = true, package = "ruff" },
    { id = "ruff", role = "lsp", bin = "ruff", enabled = true, package = "ruff" },
    {
        id = "typstyle",
        profile = "typst",
        role = "format",
        bin = "typstyle",
        enabled = true,
        package = "typstyle",
        install = false,
    },
    { id = "pyrefly", bin = "pyrefly", enabled = true, package = "pyrefly" },
    { id = "prettier", bin = "prettier", enabled = false, package = "prettier" },
}
local found = { pyrefly = true }
registry.inventory = function()
    return kinds
end
tools.command = function(record)
    if found[record.bin] then
        return "/trusted/bin/" .. record.bin
    end
    return nil, "not found", "missing"
end

local refreshes, attempts, answer = 0, 0, nil
local supported = true
package.loaded["mason-registry"] = {
    refresh = function(callback)
        refreshes = refreshes + 1
        vim.schedule(function()
            callback(true)
        end)
    end,
    get_package = function(name)
        assert(name == "ruff", "Requested unexpected package " .. name)
        return {
            is_installed = function()
                return false
            end,
            is_installable = function()
                return supported
            end,
            is_installing = function()
                return false
            end,
            install = function(_, _, callback)
                attempts = attempts + 1
                answer = callback
            end,
        }
    end,
}

local installer = require("utils.language_install")
local function wait_for(test)
    assert(vim.wait(1000, test, 5))
end

local result
assert(refreshes == 0, "Importing the module refreshed the registry")
assert(installer.run("/", function(report)
    result = report
end))
assert(not installer.run("/", function()
    error("ran duplicate command")
end))
wait_for(function()
    return answer ~= nil
end)
assert(attempts == 1 and refreshes == 1)
answer(false, "injected failure")
wait_for(function()
    return result ~= nil
end)
assert(result.ruff.status == "failed" and result.ruff.message:find("injected failure", 1, true))
assert(result[installer.report_key(kinds[3])].status == "external" and not result.pyrefly and not result.prettier)

result, answer = nil, nil
assert(installer.run("/", function(report)
    result = report
end))
wait_for(function()
    return answer ~= nil
end)
found.ruff = true
answer(true)
wait_for(function()
    return result ~= nil
end)
assert(attempts == 2 and refreshes == 2 and result.ruff.status == "installed")

result = nil
assert(installer.run("/", function(report)
    result = report
end))
wait_for(function()
    return result ~= nil
end)
assert(attempts == 2 and refreshes == 2 and not result.ruff)
found.ruff, supported, result = false, false, nil
assert(installer.run("/", function(report)
    result = report
end))
wait_for(function()
    return result ~= nil
end)
assert(attempts == 2 and result.ruff.status == "unsupported")

local original_has = vim.fn.has
vim.fn.has = function(name)
    return name == "win32" and 1 or original_has(name)
end
local languages = require("configs.languages")
languages.html, languages.css, languages.javascript = true, true, true
languages.windows_web_entries = { prettier = "C:/Tools/Web/prettier.cjs" }
local function prettier_records()
    local records = vim.tbl_filter(function(record)
        return record.enabled and record.id == "prettier"
    end, actual_inventory())
    assert(#records > 2)
    return records
end
for _, record in ipairs(prettier_records()) do
    assert(record.node_entry == languages.windows_web_entries.prettier and record.package == "prettier")
end
languages.configs.html.format[1].executable = "C:/Tools/Web/prettier.exe"
for _, record in ipairs(prettier_records()) do
    assert(record.override_conflict, "Mixed choices must reject all enabled uses")
end
languages.windows_web_entries.prettier = nil
for _, record in ipairs(prettier_records()) do
    assert(not record.override_conflict and record.executable == languages.configs.html.format[1].executable)
end

local root = assert(vim.uv.fs_mkdtemp(vim.fn.tempname() .. "-web-install-XXXXXX"))
vim.fn.mkdir(root .. "/project/src", "p")
vim.fn.mkdir(root .. "/other", "p")
vim.fn.writefile({ "{}" }, root .. "/project/package.json")
local invoking = vim.api.nvim_get_current_buf()
vim.api.nvim_buf_set_name(invoking, root .. "/project/src/main.ts")
local other = vim.api.nvim_create_buf(true, false)
vim.api.nvim_buf_set_name(other, root .. "/other/test.ts")
local web = {
    id = "prettier",
    role = "format",
    profile = "javascript",
    bin = "prettier",
    enabled = true,
    package = "prettier",
}
registry.inventory = function()
    return { web }
end
local phase, report, refreshed, web_install = "external", "", 0
tools.command = function(record, selected)
    assert(record == web and selected == root .. "/project")
    if phase == "found" then
        return "/trusted/prettier"
    end
    return nil, "fixture " .. phase, phase
end
package.loaded["mason"] = { setup = function() end }
local tracked
package.loaded["utils.lang_loader"] = {
    refresh_tools = function()
        refreshed = refreshed + 1
    end,
    init_state_tracking = function()
        tracked = true
    end,
}
local missing_parsers, parser_installs, tree_sitter = {}, {}, 1
package.loaded["configs.treesitter"] = {
    missing = function()
        return missing_parsers
    end,
}
package.loaded["nvim-treesitter"] = {
    install = function(parsers)
        parser_installs[#parser_installs + 1] = parsers
    end,
}
local executable = vim.fn.executable
vim.fn.executable = function(name)
    return name == "tree-sitter" and tree_sitter or executable(name)
end
local prebuilt = { available = false }
package.loaded["utils.windows_parsers"] = {
    enabled = function()
        return prebuilt.available
    end,
    install = function(parsers)
        prebuilt.requested = parsers
        return { "rust" }
    end,
}
package.loaded["mason-registry"].get_package = function(name)
    assert(name == "prettier")
    return {
        is_installed = function()
            return false
        end,
        is_installable = function()
            return true
        end,
        is_installing = function()
            return false
        end,
        install = function(_, _, callback)
            web_install = callback
        end,
    }
end
vim.notify = function(message)
    report = message
end
vim.iter(require("plugins.tools"))
    :find(function(spec)
        return spec[1] == "mason-org/mason.nvim"
    end)
    .config()
assert(tracked, "loading Mason must record the cleanup baseline")
vim.cmd.LanguageToolsInstall()
wait_for(function()
    return refreshed == 1
end)
assert(report:find("externa", 1, true) and refreshes == 3 and not web_install)
phase = "unavailable"
vim.cmd.LanguageToolsInstall()
wait_for(function()
    return refreshed == 2
end)
assert(report:find("no disponible", 1, true) and refreshes == 3 and not web_install)
phase = "missing"
vim.cmd.LanguageToolsInstall()
wait_for(function()
    return web_install ~= nil
end)
vim.api.nvim_set_current_buf(other)
phase = "found"
web_install(true)
wait_for(function()
    return refreshed == 3
end)
assert(report == "prettier: instalada" and refreshes == 4)
assert(#parser_installs == 0, "installed parsers must not be rebuilt")

vim.api.nvim_set_current_buf(invoking)
missing_parsers = { "python", "rust" }
vim.cmd.LanguageToolsInstall()
wait_for(function()
    return refreshed == 4
end)
assert(vim.deep_equal(parser_installs, { { "python", "rust" } }))
tree_sitter = 0
vim.cmd.LanguageToolsInstall()
wait_for(function()
    return refreshed == 5
end)
assert(#parser_installs == 1 and report:find("tree-sitter: externa", 1, true) and report:find("python, rust", 1, true))
prebuilt.available = true
vim.cmd.LanguageToolsInstall()
wait_for(function()
    return refreshed == 6
end)
assert(vim.deep_equal(prebuilt.requested, missing_parsers) and report:find("compilar rust.", 1, true))
vim.fn.delete(root, "rf")
print("Explicit provisioning, shared packages, exclusions and retry checks passed.")
