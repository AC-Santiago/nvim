local registry = require("utils.language_registry")
local tools = require("utils.language_tools")
local windows_lint = vim.fn.has("win32") == 1 and require("utils.windows_lint")
local M = {}
local by_filetype

function M.refresh()
    by_filetype = {}
    for _, record in ipairs(registry.inventory()) do
        if record.enabled and record.role == "lint" and (not windows_lint or windows_lint.supports(record.id)) then
            by_filetype[record.filetype] = by_filetype[record.filetype] or {}
            table.insert(by_filetype[record.filetype], record)
        end
    end
end

---Eventos que cargan nvim-lint: solo los tipos de archivo con linters.
function M.events()
    return vim.tbl_map(function(filetype)
        return "FileType " .. filetype
    end, vim.tbl_keys(by_filetype))
end

local function run(bufnr, record)
    local lint = require("lint")
    local native = lint.linters[record.id]
    if not native then
        vim.notify_once("nvim-lint no conoce el linter " .. record.id, vim.log.levels.WARN)
        return
    end
    if type(native) == "function" then
        native = native()
    end
    if not record.bin and type(native.cmd) == "string" then
        record.bin = native.cmd
    end

    local linter = vim.tbl_deep_extend("force", native, record.options)
    local cwd = tools.workspace(bufnr, linter.cwd, linter.root_markers)
    local command, reason, status, node_entry = tools.command(record, cwd)
    if not command then
        if status ~= "missing" then
            vim.notify_once(
                ("Linter %s: %s. Revisa :LanguageToolsInstall."):format(record.id, reason),
                vim.log.levels.WARN
            )
        end
        return
    end

    linter.cmd = command
    if windows_lint then
        windows_lint.run(record.id, bufnr, cwd, linter, node_entry)
        return
    end
    lint.try_lint(record.id, {
        cwd = cwd,
        wrap_linter = function(defaults)
            linter.name = linter.name or defaults.name
            return linter
        end,
    })
end

function M.try_lint()
    local bufnr = vim.api.nvim_get_current_buf()
    if vim.bo[bufnr].buftype ~= "" then
        return
    end
    for _, record in ipairs(by_filetype[vim.bo[bufnr].filetype] or {}) do
        run(bufnr, record)
    end
end

function M.setup()
    vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
        group = vim.api.nvim_create_augroup("LanguageLint", { clear = true }),
        callback = M.try_lint,
    })
end

M.refresh()
return M
