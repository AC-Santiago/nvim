local function diagnostics(items)
    local diagnostics = {}
    for _, diagnostic in ipairs(items) do
        if diagnostic.severity and diagnostic.labels and #diagnostic.labels > 0 then
            local severity = vim.diagnostic.severity.ERROR
            if diagnostic.severity == "warning" then
                severity = vim.diagnostic.severity.WARN
            elseif diagnostic.severity == "info" then
                severity = vim.diagnostic.severity.INFO
            elseif diagnostic.severity == "hint" then
                severity = vim.diagnostic.severity.HINT
            end

            local label = diagnostic.labels[1]
            local span = label.span

            table.insert(diagnostics, {
                lnum = (span.line or 1) - 1,
                col = (span.column or 1) - 1,
                end_lnum = (span.line or 1) - 1,
                end_col = ((span.column or 1) + (span.length or 1)) - 1,
                severity = severity,
                message = diagnostic.message or "",
                source = "oxlint",
                code = diagnostic.code,
            })
        end
    end
    return diagnostics
end

-- Configuración personalizada de oxlint
local oxlint = {
    stdin = false,
    root_markers = { ".oxlintrc.json", "package.json" },
    args = {
        "--format",
        "json", -- Formato JSON para parsing más fácil
        "--quiet", -- Solo mostrar errores y warnings
    },
    stream = "stdout",
    ignore_exitcode = true,
    parser = function(output, _)
        local ok, decoded = pcall(vim.json.decode, output)
        if not ok or not decoded or not decoded.diagnostics then
            return {}
        end

        return diagnostics(decoded.diagnostics)
    end,
}

local function integer_at_least(value, minimum)
    return type(value) == "number" and value >= minimum and value % 1 == 0
end

local function windows_diagnostics(result)
    if result.signal ~= 0 or (result.code ~= 0 and result.code ~= 1) then
        return nil, ("exit %d, signal %d: %s"):format(result.code, result.signal, vim.trim(result.stderr or ""))
    end
    local ok, decoded = pcall(vim.json.decode, result.stdout or "")
    local items = ok and type(decoded) == "table" and decoded.diagnostics
    if not vim.islist(items) or (result.code == 0) ~= (#items == 0) then
        return nil, "unexpected JSON diagnostics or exit code"
    end
    for _, item in ipairs(items) do
        local label = type(item) == "table" and type(item.labels) == "table" and item.labels[1]
        local span = type(label) == "table" and label.span
        if
            type(span) ~= "table"
            or type(item.code) ~= "string"
            or type(item.message) ~= "string"
            or type(item.severity) ~= "string"
            or not integer_at_least(span.line, 1)
            or not integer_at_least(span.column, 1)
            or not integer_at_least(span.length, 0)
        then
            return nil, "invalid JSON diagnostic"
        end
    end
    return diagnostics(items)
end

local generation = 0

local function run(bufnr, cwd, linter, node_entry)
    local api = vim.api
    local filename = api.nvim_buf_get_name(bufnr)
    if vim.bo[bufnr].modified or filename == "" or vim.fn.filereadable(filename) ~= 1 then
        return
    end

    local argv = { linter.cmd }
    if node_entry then
        argv[#argv + 1] = node_entry
    end
    vim.list_extend(argv, linter.args)
    argv[#argv + 1] = filename

    local changedtick = api.nvim_buf_get_changedtick(bufnr)
    generation = generation + 1
    local request = generation
    vim.b[bufnr].oxlint_generation = request

    local function report(reason)
        vim.notify("Oxlint (" .. linter.cmd .. "): " .. reason .. ". Check :LanguageToolsInstall.", vim.log.levels.WARN)
    end

    local function on_exit(result)
        if
            not api.nvim_buf_is_valid(bufnr)
            or api.nvim_buf_get_name(bufnr) ~= filename
            or api.nvim_buf_get_changedtick(bufnr) ~= changedtick
            or vim.b[bufnr].oxlint_generation ~= request
        then
            return
        end
        local items, reason = windows_diagnostics(result)
        if items then
            vim.diagnostic.set(require("lint").get_namespace("oxlint"), bufnr, items)
        else
            report(reason)
        end
    end

    local options = { cwd = cwd, env = linter.env, text = true }
    local ok, err = pcall(vim.system, argv, options, vim.schedule_wrap(on_exit))
    if not ok then
        report(tostring(err))
    end
end

return { oxlint = oxlint, run = run }
