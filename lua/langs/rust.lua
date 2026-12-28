return {
    filetypes = { "rust" },
    parsers = { "rust", "ron" },
    lsp = { { id = "rust_analyzer", package = "rust-analyzer", bin = "rust-analyzer", owner = "rustaceanvim" } },
    dap = { { id = "codelldb", package = "codelldb", bin = "codelldb" } },
    plugins = {
        {
            "mrcjkb/rustaceanvim",
            version = vim.version.range("6"),
            config = function()
                require("configs.rustaceanvim")
            end,
        },
        {
            "saecki/crates.nvim",
            event = "BufRead Cargo.toml",
            config = function()
                require("crates").setup({
                    completion = { crates = { enabled = true } },
                    lsp = { enabled = true, actions = true, completion = true, hover = true },
                })
            end,
        },
    },
}
