return {
    { "neovim/nvim-lspconfig" },
    { "nvim-treesitter/nvim-treesitter", version = "main" },
    { "mason-org/mason.nvim", cmd = { "Mason", "MasonInstall", "MasonUpdate", "LanguageToolsInstall" } },
    { "stevearc/conform.nvim", event = "BufWritePre", cmd = "ConformInfo" },
    { "mfussenegger/nvim-lint", lazy = true },
}
