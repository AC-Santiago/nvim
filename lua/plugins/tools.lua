local lint = require("configs.lint")

return {
    {
        "neovim/nvim-lspconfig",
        event = { "BufReadPre", "BufNewFile" },
        deps = { "blink.cmp" }, -- registra sus capacidades en "*" antes de activar servidores
        config = function()
            require("configs.lsp")
        end,
    },
    {
        "nvim-treesitter/nvim-treesitter",
        version = "main",
        config = function()
            require("configs.treesitter").setup()
        end,
        build = function()
            if vim.fn.executable("tree-sitter") == 1 then
                require("pack").load("nvim-treesitter")
                require("nvim-treesitter").update()
            end
        end,
    },
    {
        "mason-org/mason.nvim",
        cmd = { "Mason", "MasonInstall", "MasonUpdate", "LanguageToolsInstall" },
        deps = { "nvim-lspconfig", "conform.nvim", "nvim-lint" }, -- definen el comando de los registros sin `bin`
        config = function()
            require("mason").setup({
                PATH = "skip",
                ui = {
                    icons = {
                        package_pending = " ",
                        package_installed = " ",
                        package_uninstalled = " ",
                    },
                },
                max_concurrent_installers = 10,
            })
            require("utils.lang_loader").init_state_tracking()
            vim.api.nvim_create_user_command("LanguageToolsInstall", require("utils.language_command").run, {
                desc = "Instalar las herramientas que faltan de los lenguajes activos",
            })
        end,
    },
    {
        "stevearc/conform.nvim",
        event = { "BufReadPre", "BufNewFile", "FileType" }, -- en BufWritePre el primer guardado no se formatearía
        cmd = "ConformInfo",
        config = function()
            require("configs.conform").setup()
        end,
    },
    { "mfussenegger/nvim-lint", event = lint.events(), config = lint.setup },
}
