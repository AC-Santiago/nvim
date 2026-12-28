local M = { toby = require("themes.toby"), halo = require("themes.halo") }

---El tema activo, o Toby si es uno ajeno.
function M.current()
    return M[vim.g.colors_name] or M.toby
end

function M.apply(name)
    vim.cmd.highlight("clear")
    vim.o.background = "dark"
    vim.g.colors_name = name

    local c = M[name].palette
    for group, attributes in pairs(require("themes.highlights")(c)) do
        vim.api.nvim_set_hl(0, group, attributes)
    end

    local normal = { c.bg_alt, c.error, c.ok, c.string, c.func, c.keyword, c.special, c.fg }
    local bright = { c.muted, c.error, c.ok, c.string, c.func, c.keyword, c.special, c.fg_bright }
    for index = 1, 8 do
        vim.g["terminal_color_" .. index - 1] = normal[index]
        vim.g["terminal_color_" .. index + 7] = bright[index]
    end
end

return M
