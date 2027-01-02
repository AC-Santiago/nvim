local M = {}
local api = vim.api
local pixel = require("ui.pixel")
local themes = require("themes")
local track_length = 10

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

pixel.define("StatusLineMode", { reverse = true, bold = true })

local emblems = vim.defaulttable(function(art)
    return vim.iter(pixel.lines(art.emblem, art.colors)[1]):fold("", function(text, part)
        return text .. (part.hl and "%$" .. part.hl .. "$" or "") .. part[1] .. "%*"
    end)
end)

local function mode()
    local name, group = unpack(modes[api.nvim_get_mode().mode:sub(1, 1)])
    return ("%%$%s$\u{e0b6}%%$StatusLineMode$%s%%*%%$%s$\u{e0b4}%%*"):format(group, name, group)
end

local function file(buffer)
    local path = api.nvim_buf_get_name(buffer)
    local name = vim.fs.basename(path)
    if name == "" then
        local filetype = vim.bo[buffer].filetype
        name = filetype ~= "" and filetype or "Sin nombre"
    end
    local icon, group = require("ui.icon")("file", name)
    local modified = vim.bo[buffer].modified and " ●" or ""
    local remote = vim.startswith(path, "zennotes://") and " \u{f0c2}" or ""
    return ("  %%$%s$%s%%* %s%s%s%%r"):format(group, icon, escape(name), remote, modified)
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
    -- Neovim 0.12 devuelve el «%» ya escapado; 0.13, no.
    local status = escape((vim.trim(vim.ui.progress_status()):gsub("%%%%", "%%")))
    return status ~= "" and "%$DiagnosticInfo$" .. status .. "%*  " or ""
end

local function clients(buffer)
    if not package.loaded["vim.lsp"] then
        return ""
    end
    local names = vim.tbl_map(function(client)
        return client.name
    end, vim.lsp.get_clients({ bufnr = buffer }))
    local icon = themes.current().lsp_icon
    return #names > 0 and ("%%$DiagnosticOk$%s %s%%*  "):format(icon, escape(table.concat(names, " "))) or ""
end

---Avance por el archivo, dibujado con los iconos del tema.
local function track(window)
    if vim.o.columns < 100 then
        return ""
    end
    local line, last = vim.fn.line(".", window), vim.fn.line("$", window)
    local style = themes.current().track
    local position = math.floor((line - 1) / math.max(last - 1, 1) * (track_length - 1))
    return ("%%$%s$%s%s%s%%*%%$NonText$%s%%*%%$%s$%s%%*  "):format(
        style.group,
        style.start or "",
        style.before:rep(position),
        style.at,
        style.after:rep(track_length - 1 - position),
        style.group,
        style.finish or ""
    )
end

function M.render()
    local buffer = api.nvim_win_get_buf(vim.g.statusline_winid)
    return table.concat({
        " ",
        emblems[themes.current().art],
        " ",
        mode(),
        file(buffer),
        "%<",
        git(buffer),
        "%=",
        progress(),
        diagnostics(buffer),
        clients(buffer),
        track(vim.g.statusline_winid),
        "Ln %l, Col %v ",
    })
end

return M
