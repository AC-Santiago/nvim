local filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" }

return {
    filetypes = filetypes,
    parsers = { "javascript", "typescript", "tsx", "jsx", "json", "jsonc", "jsdoc" },
    lsp = { { id = "vtsls", package = "vtsls", bin = "vtsls" } },
    format = {
        {
            id = "prettier",
            package = "prettier",
            bin = "prettier",
            filetypes = vim.list_extend({ "json", "jsonc" }, filetypes),
        },
    },
    lint = { { id = "oxlint", package = "oxlint", bin = "oxlint" } },
    dap = { { id = "js-debug-adapter", package = "js-debug-adapter", bin = "js-debug-adapter" } },
}
