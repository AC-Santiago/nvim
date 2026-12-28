local M = {}
local groups = {}

---Define un grupo que sobrevive a los cambios de tema.
function M.define(name, attributes)
    groups[name] = attributes
    vim.api.nvim_set_hl(0, name, attributes)
end

vim.api.nvim_create_autocmd("ColorScheme", {
    callback = function()
        for name, attributes in pairs(groups) do
            vim.api.nvim_set_hl(0, name, attributes)
        end
    end,
})

local function group(fg, bg)
    local name = "Pixel" .. (fg .. (bg or "")):gsub("#", "")
    if not groups[name] then
        M.define(name, { fg = fg, bg = bg })
    end
    return name
end

---Dos píxeles por celda: el de arriba es el texto y el de abajo, el fondo.
---@param top? string
---@param bottom? string
local function cell(top, bottom)
    if not top and not bottom then
        return " "
    elseif not bottom or top == bottom then
        return bottom and "█" or "▀", group(top)
    elseif not top then
        return "▄", group(bottom)
    end
    return "▀", group(top, bottom)
end

---@param rows string[] Un carácter por píxel; los que no están en `colors` son transparentes
---@param colors table<string, string>
---@return { [1]: string, hl?: string }[][] Una lista de textos por línea de pantalla
function M.lines(rows, colors)
    local lines = {}
    for row = 1, #rows, 2 do
        local line = {}
        for column = 1, #rows[row] do
            local text, hl = cell(colors[rows[row]:sub(column, column)], colors[rows[row + 1]:sub(column, column)])
            local last = line[#line]
            if last and last.hl == hl then
                last[1] = last[1] .. text
            else
                line[#line + 1] = { text, hl = hl }
            end
        end
        lines[#lines + 1] = line
    end
    return lines
end

return M
