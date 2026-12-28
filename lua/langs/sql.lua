return {
    filetypes = { "sql", "mysql" },
    parsers = { "sql" },
    lsp = { { id = "sqlls", package = "sqlls", bin = "sql-language-server" } },
    format = {
        { id = "sql-formatter", package = "sql-formatter", bin = "sql-formatter", filetypes = { "sql" } },
    },
    plugins = {
        { "tpope/vim-dadbod", cmd = "DB" },
        { "kristijanhusak/vim-dadbod-completion", lazy = true },
        {
            "kristijanhusak/vim-dadbod-ui",
            deps = { "vim-dadbod", "vim-dadbod-completion" },
            cmd = { "DBUI", "DBUIToggle", "DBUIAddConnection", "DBUIFindBuffer" },
            keys = {
                { "<leader>du", "<cmd>DBUI<cr>", desc = "Database UI" },
                { "<C-Enter>", "<cmd>DB < %<CR>", desc = "Runs SQL in current buffer" },
                { "<C-Enter>", ":DB<CR>", mode = "v", desc = "Runs SQL in visual selection" },
            },
        },
    },
}
