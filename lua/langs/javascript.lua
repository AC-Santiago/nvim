local prettier = require("utils.language_prettier")
local filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" }

local function organize_imports(_, context)
    local client = vim.lsp.get_client_by_id(context.client_id)
    if client then
        client:exec_cmd({
            command = "_typescript.organizeImports",
            arguments = { vim.api.nvim_buf_get_name(context.bufnr) },
        }, { bufnr = context.bufnr })
    end
end

local severities = {
    warning = vim.diagnostic.severity.WARN,
    info = vim.diagnostic.severity.INFO,
    hint = vim.diagnostic.severity.HINT,
}

local function parse_oxlint(output)
    local ok, decoded = pcall(vim.json.decode, output)
    if not ok or not decoded or not decoded.diagnostics then
        return {}
    end
    local diagnostics = {}
    for _, item in ipairs(decoded.diagnostics) do
        if item.severity and item.labels and #item.labels > 0 then
            local span = item.labels[1].span
            local line, column = (span.line or 1) - 1, (span.column or 1) - 1
            diagnostics[#diagnostics + 1] = {
                lnum = line,
                col = column,
                end_lnum = line,
                end_col = column + (span.length or 1),
                severity = severities[item.severity] or vim.diagnostic.severity.ERROR,
                message = item.message or "",
                source = "oxlint",
                code = item.code,
            }
        end
    end
    return diagnostics
end

return {
    filetypes = filetypes,
    parsers = { "javascript", "typescript", "tsx", "json", "jsdoc" },
    lsp = {
        {
            id = "vtsls",
            package = "vtsls",
            bin = "vtsls",
            options = {
                init_options = {
                    preferences = { disableSuggestions = true, importModuleSpecifierPreference = "relative" },
                },
                settings = {
                    javascript = { format = { enable = false } },
                    typescript = { format = { enable = false } },
                },
                commands = { OrganizeImports = organize_imports },
            },
        },
    },
    format = {
        prettier({
            "--trailing-comma",
            "es5",
            "--semi",
            "--print-width",
            "100",
            "--bracket-spacing",
            "--arrow-parens",
            "avoid",
        }, vim.list_extend({ "json", "jsonc" }, filetypes)),
    },
    lint = {
        {
            id = "oxlint",
            package = "oxlint",
            bin = "oxlint",
            options = {
                stdin = false,
                root_markers = { ".oxlintrc.json", "package.json" },
                args = { "--format", "json", "--quiet" },
                stream = "stdout",
                ignore_exitcode = true,
                parser = parse_oxlint,
            },
        },
    },
    dap = { { id = "js-debug-adapter", package = "js-debug-adapter", bin = "js-debug-adapter" } },
}
