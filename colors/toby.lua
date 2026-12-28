vim.cmd.highlight("clear")
vim.o.background = "dark"
vim.g.colors_name = "toby"

for group, attributes in pairs(require("toby.highlights")) do
    vim.api.nvim_set_hl(0, group, attributes)
end

local c = require("toby.palette")
local normal = { c.bg_alt, c.error, c.ok, c.string, c.func, c.keyword, c.special, c.fg }
local bright = { c.muted, c.error, c.ok, c.string, c.func, c.keyword, c.special, c.fg_bright }
for index = 1, 8 do
    vim.g["terminal_color_" .. index - 1] = normal[index]
    vim.g["terminal_color_" .. index + 7] = bright[index]
end
