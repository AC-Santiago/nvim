local M = {}

local function install_parsers(report)
    local missing = require("configs.treesitter").missing()
    local prebuilt = require("utils.windows_parsers")
    if prebuilt.enabled() then
        missing = prebuilt.install(missing)
    end
    if #missing == 0 then
        return
    end
    if vim.fn.executable("tree-sitter") ~= 1 then
        report["tree-sitter"] = {
            status = "external",
            message = "Install the tree-sitter CLI to build " .. table.concat(missing, ", ") .. ".",
        }
        return
    end
    require("nvim-treesitter").install(missing, { force = true, summary = true })
end

local function finish(report)
    require("utils.lang_loader").refresh_tools()
    install_parsers(report)
    local messages = {}
    for _, name in ipairs(vim.fn.sort(vim.tbl_keys(report))) do
        local result = report[name]
        local message = result.message and (". " .. result.message) or ""
        messages[#messages + 1] = ("%s: %s%s"):format(name, result.status, message)
    end
    if #messages == 0 then
        messages[1] = "No language tools need installation."
    end
    vim.notify(table.concat(messages, "\n"), vim.log.levels.INFO)
end

---En Windows, Typstyle solo cuenta como disponible si su ejecutable responde.
local function probe_typstyle(workspace, report)
    local typstyle = vim.iter(require("utils.language_registry").inventory()):find(function(record)
        return record.enabled and record.role == "format" and record.id == "typstyle"
    end)
    if not typstyle then
        finish(report)
        return
    end
    require("utils.language_typstyle").probe(typstyle, workspace, true, function(path, message)
        if not path then
            report[require("utils.language_install").report_key(typstyle)] = {
                status = "external",
                message = (message or "Typstyle unavailable") .. ". Use the official Windows x64 Typstyle executable.",
            }
        end
        finish(report)
    end)
end

function M.run()
    local tools = require("utils.language_tools")
    local windows = vim.fn.has("win32") == 1
    local bufnr = vim.api.nvim_get_current_buf()
    local workspace = tools.workspace(bufnr)
    local started = require("utils.language_install").run(workspace, function(report)
        if windows then
            probe_typstyle(workspace, report)
        else
            finish(report)
        end
    end, windows and tools.web_workspace(bufnr) or nil)
    if not started then
        vim.notify("Language tool installation is already running.", vim.log.levels.INFO)
    end
end

return M
