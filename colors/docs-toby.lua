local theme = require("themes.toby-theme")

vim.o.background = "dark"
vim.cmd.highlight("clear")
vim.g.colors_name = "docs-toby"

for _, highlights in pairs(theme.polish_hl) do
    for group, opts in pairs(highlights) do
        vim.api.nvim_set_hl(0, group, opts)
    end
end
