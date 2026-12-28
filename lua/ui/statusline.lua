local M = {}
local api = vim.api

local modes = {
    n = { "NORMAL", "Function" },
    v = { "VISUAL", "Constant" },
    V = { "V-LINE", "Constant" },
    ["\22"] = { "V-BLOCK", "Constant" },
    s = { "SELECT", "Constant" },
    S = { "S-LINE", "Constant" },
    ["\19"] = { "S-BLOCK", "Constant" },
    i = { "INSERT", "String" },
    R = { "REPLACE", "DiagnosticError" },
    c = { "COMMAND", "Keyword" },
    r = { "PROMPT", "DiagnosticWarn" },
    ["!"] = { "SHELL", "DiagnosticOk" },
    t = { "TERMINAL", "DiagnosticOk" },
}

local function escape(text)
    return (text:gsub("%%", "%%%%"))
end

local function mode()
    local name, group = unpack(modes[api.nvim_get_mode().mode:sub(1, 1)])
    return ("%%#TabLineSel#%%$%s$ %s %%*"):format(group, name)
end

local function file(buffer)
    local path = api.nvim_buf_get_name(buffer)
    local name = vim.fs.basename(path)
    if name == "" then
        local filetype = vim.bo[buffer].filetype
        name = filetype ~= "" and filetype or "Sin nombre"
    end
    local icon, group = require("mini.icons").get("file", name)
    local modified = vim.bo[buffer].modified and " ●" or ""
    return ("  %%$%s$%s%%* %s%s%%r"):format(group, icon, escape(name), modified)
end

local function git(buffer)
    local status = vim.b[buffer].gitsigns_status_dict
    if not status or (status.head or "") == "" then
        return ""
    end
    local parts = { ("  %%$DiagnosticHint$\u{ea68} %s"):format(escape(status.head)) }
    for _, change in ipairs({ { "added", "Added", "+" }, { "changed", "Changed", "~" }, { "removed", "Removed", "-" } }) do
        local count = status[change[1]] or 0
        if count > 0 then
            parts[#parts + 1] = ("%%$%s$%s%d"):format(change[2], change[3], count)
        end
    end
    return table.concat(parts, " ") .. "%*"
end

local function diagnostics(buffer)
    local status = package.loaded["vim.diagnostic"] and vim.diagnostic.status(buffer) or ""
    return status ~= "" and status .. "  " or ""
end

local function progress()
    local status = vim.ui.progress_status()
    return status ~= "" and "%$DiagnosticInfo$" .. status .. "%* " or ""
end

local function clients(buffer)
    if not package.loaded["vim.lsp"] then
        return ""
    end
    local names = vim.tbl_map(function(client)
        return client.name
    end, vim.lsp.get_clients({ bufnr = buffer }))
    return #names > 0 and ("%%$DiagnosticOk$\u{f085}  %s%%*  "):format(escape(table.concat(names, " "))) or ""
end

function M.render()
    local buffer = api.nvim_win_get_buf(vim.g.statusline_winid)
    return table.concat({
        mode(),
        file(buffer),
        "%<",
        git(buffer),
        "%=",
        progress(),
        diagnostics(buffer),
        clients(buffer),
        "Ln %l, Col %v ",
    })
end

return M
