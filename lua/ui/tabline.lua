local M = {}
local api = vim.api

-- nvim_list_bufs recorre la misma lista que :bnext.
local function listed_buffers()
    return vim.tbl_filter(function(buffer)
        return vim.bo[buffer].buflisted
    end, api.nvim_list_bufs())
end

local function selected_buffer()
    local current = api.nvim_get_current_buf()
    return vim.bo[current].buflisted and current or vim.fn.winbufnr(vim.fn.winnr("#"))
end

local function names(buffers)
    local result, repeated = {}, {}
    for index, buffer in ipairs(buffers) do
        local name = vim.fs.basename(api.nvim_buf_get_name(buffer))
        result[index] = name ~= "" and name or "Sin nombre"
        repeated[name] = repeated[name] ~= nil
    end
    for index, buffer in ipairs(buffers) do
        if repeated[result[index]] then
            local parent = vim.fs.dirname(api.nvim_buf_get_name(buffer))
            result[index] = vim.fs.basename(parent) .. "/" .. result[index]
        end
    end
    return result
end

local function cell(buffer, name, selected)
    local icon, group = require("mini.icons").get("file", name)
    local modified = vim.bo[buffer].modified and " ●" or ""
    local base = selected and "TabLineSel" or "TabLine"
    return {
        width = api.nvim_strwidth((" %s %s%s "):format(icon, name, modified)),
        text = ("%%%d@v:lua.require'ui.tabline'.click@%%#%s# %%$%s$%s%%#%s# %s%s %%X"):format(
            buffer,
            base,
            group,
            icon,
            base,
            name:gsub("%%", "%%%%"),
            modified
        ),
    }
end

--- Amplía desde la celda activa hacia ambos lados mientras quepan.
function M.visible_range(widths, active, room)
    local first, last = active, active
    room = room - widths[active]
    local grew = true
    while grew do
        grew = false
        if last < #widths and widths[last + 1] <= room then
            last, grew = last + 1, true
            room = room - widths[last]
        end
        if first > 1 and widths[first - 1] <= room then
            first, grew = first - 1, true
            room = room - widths[first]
        end
    end
    return first, last
end

local function tabpages()
    local tabs = api.nvim_list_tabpages()
    if #tabs == 1 then
        return "", 0
    end
    local current, text, width = api.nvim_get_current_tabpage(), "", 0
    for index, tab in ipairs(tabs) do
        text = text .. ("%%%dT%%#%s# %d "):format(index, tab == current and "TabLineSel" or "TabLine", index)
        width = width + #tostring(index) + 2
    end
    return "%#TabLineFill#%=" .. text .. "%T", width
end

function M.click(buffer, _, button)
    if button ~= "l" then
        return
    end
    if not vim.bo.buflisted then
        vim.cmd.wincmd("p")
    end
    vim.cmd.buffer(buffer)
end

function M.render()
    local buffers = listed_buffers()
    local tabs, tabs_width = tabpages()
    if #buffers == 0 then
        return "%#TabLineFill#" .. tabs
    end

    local selected, labels = selected_buffer(), names(buffers)
    local active, cells, widths = 1, {}, {}
    for index, buffer in ipairs(buffers) do
        cells[index] = cell(buffer, labels[index], buffer == selected)
        widths[index] = cells[index].width
        active = buffer == selected and index or active
    end

    local first, last = M.visible_range(widths, active, vim.o.columns - tabs_width - 4)
    local parts = {}
    for index = first, last do
        parts[#parts + 1] = cells[index].text
    end
    return table.concat({
        first > 1 and "%#TabLine#‹ " or "",
        table.concat(parts),
        last < #cells and "%#TabLine# ›" or "",
        "%#TabLineFill#",
        tabs,
    })
end

return M
