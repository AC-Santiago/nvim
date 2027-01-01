vim.g.db_ui_use_nerd_fonts = 1

return {
    filetypes = { "sql", "mysql" },
    parsers = { "sql" },
    lsp = { { id = "sqlls", package = "sqlls", bin = "sql-language-server" } },
    format = {
        {
            id = "sql-formatter",
            package = "sql-formatter",
            bin = "sql-formatter",
            filetypes = { "sql" },
            options = {
                inherit = "sql_formatter",
                args = {
                    "--config",
                    vim.fn.stdpath("config") .. "/.sqlformatterrc.json",
                    "--language",
                    "postgresql",
                },
            },
        },
    },
    plugins = {
        { "tpope/vim-dadbod", cmd = "DB" },
        { "kristijanhusak/vim-dadbod-completion", lazy = true },
        {
            "kristijanhusak/vim-dadbod-ui",
            deps = { "vim-dadbod", "vim-dadbod-completion" },
            cmd = { "DBUI", "DBUIToggle", "DBUIAddConnection", "DBUIFindBuffer" },
            keys = {
                { "<leader>du", "<cmd>DBUI<cr>", desc = "Abrir la interfaz de bases de datos" },
                { "<C-Enter>", "<cmd>DB < %<CR>", desc = "Ejecutar el archivo SQL" },
                { "<C-Enter>", ":DB<CR>", mode = "v", desc = "Ejecutar la selección SQL" },
            },
        },
    },
}
