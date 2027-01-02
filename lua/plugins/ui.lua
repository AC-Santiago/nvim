return {
    {
        "nvim-mini/mini.nvim",
        config = function()
            local icons = require("mini.icons")
            icons.setup()
            -- El árbol de :Gitsigns diffthis solo conoce nvim-web-devicons.
            icons.mock_nvim_web_devicons()
            vim.api.nvim_create_autocmd("InsertEnter", {
                once = true,
                callback = function()
                    require("mini.pairs").setup()
                end,
            })
        end,
    },
    {
        "folke/snacks.nvim",
        version = vim.version.range("2"),
        config = function()
            require("snacks").setup({
                bigfile = {},
                dashboard = require("ui.dashboard"),
                image = {
                    enabled = vim.fn.has("win32") == 0 and not vim.g.neovide,
                    doc = { inline = false },
                    math = { enabled = false },
                },
                indent = {},
                input = {},
                notifier = {},
                picker = {
                    sources = {
                        explorer = { hidden = true, layout = { layout = { width = 30, min_width = 30 } } },
                    },
                },
                quickfile = {},
                scope = {},
                statuscolumn = {},
                words = {},
            })
        end,
    },
    {
        "folke/which-key.nvim",
        event = "Later",
        config = function()
            require("which-key").setup({
                spec = {
                    { "<leader>a", group = "IA", mode = { "n", "x" } },
                    { "<leader>f", group = "Buscar" },
                    { "<leader>g", group = "Git", mode = { "n", "x" } },
                    { "<leader>o", group = "ZenNotes", mode = { "n", "x" } },
                    { "<leader>s", group = "Búsqueda", mode = { "n", "x" } },
                    { "<leader>u", group = "Alternar" },
                },
            })
        end,
    },
}
