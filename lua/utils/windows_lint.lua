-- nvim-lint envuelve cada proceso en cmd.exe en Windows: estos linters se lanzan directamente.
local api = vim.api
local M = {}
local generation = 0

local function integer_at_least(value, minimum)
    return type(value) == "number" and value >= minimum and value % 1 == 0
end

local function decode(output)
    local ok, value = pcall(vim.json.decode, output or "")
    return ok and value or nil
end

local function valid_position(position)
    return type(position) == "table" and integer_at_least(position.row, 1) and integer_at_least(position.column, 1)
end

local function count_ruff(result)
    local items = decode(result.stdout)
    if not vim.islist(items) or not result.stdout:match("^%s*%[") then
        return nil, "los diagnósticos no son JSON válido"
    end
    for _, item in ipairs(items) do
        if
            type(item) ~= "table"
            or type(item.code) ~= "string"
            or type(item.message) ~= "string"
            or not valid_position(item.location)
            or not valid_position(item.end_location)
        then
            return nil, "los diagnósticos no son JSON válido"
        end
    end
    return #items
end

local function count_oxlint(result)
    local decoded = decode(result.stdout)
    local items = type(decoded) == "table" and decoded.diagnostics
    if not vim.islist(items) or (result.code == 0) ~= (#items == 0) then
        return nil, "los diagnósticos no concuerdan con el código de salida"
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
            return nil, "hay un diagnóstico mal formado"
        end
    end
    return #items
end

local linters = {
    ruff = { label = "Ruff lint", count = count_ruff },
    oxlint = { label = "Oxlint", count = count_oxlint },
}

function M.supports(id)
    return linters[id] ~= nil
end

local function diagnostics(id, parser, result)
    if result.signal ~= 0 or (result.code ~= 0 and result.code ~= 1) then
        return nil, ("código %d, señal %d: %s"):format(result.code, result.signal, vim.trim(result.stderr or ""))
    end
    local count, reason = linters[id].count(result)
    if not count then
        return nil, reason
    end
    local parsed, items = pcall(parser, result.stdout)
    if not parsed or type(items) ~= "table" or #items ~= count then
        return nil, "no se pudieron interpretar los diagnósticos"
    end
    return items
end

local function command(linter, filename, node_entry)
    local argv = { linter.cmd, node_entry }
    for _, argument in ipairs(linter.args) do
        argv[#argv + 1] = type(argument) == "function" and argument() or argument
    end
    if not linter.stdin then
        argv[#argv + 1] = filename
    end
    return argv
end

function M.run(id, bufnr, cwd, linter, node_entry)
    local filename = api.nvim_buf_get_name(bufnr)
    if not linter.stdin and (vim.bo[bufnr].modified or vim.fn.filereadable(filename) ~= 1) then
        return
    end

    local changedtick = api.nvim_buf_get_changedtick(bufnr)
    local variable = id .. "_lint_generation"
    generation = generation + 1
    local request = generation
    vim.b[bufnr][variable] = request

    local function report(reason)
        local message = ("%s (%s): %s. Revisa :LanguageToolsInstall."):format(linters[id].label, linter.cmd, reason)
        vim.notify(message, vim.log.levels.WARN)
    end

    local function on_exit(result)
        if
            not api.nvim_buf_is_valid(bufnr)
            or api.nvim_buf_get_name(bufnr) ~= filename
            or api.nvim_buf_get_changedtick(bufnr) ~= changedtick
            or vim.b[bufnr][variable] ~= request
        then
            return
        end
        local items, reason = diagnostics(id, linter.parser, result)
        if items then
            vim.diagnostic.set(require("lint").get_namespace(id), bufnr, items)
        else
            report(reason)
        end
    end

    local options = { cwd = cwd, env = linter.env, text = true }
    if linter.stdin then
        options.stdin = table.concat(api.nvim_buf_get_lines(bufnr, 0, -1, false), "\n") .. "\n"
    end
    local ok, err = pcall(vim.system, command(linter, filename, node_entry), options, vim.schedule_wrap(on_exit))
    if not ok then
        report(tostring(err))
    end
end

return M
