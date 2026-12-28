return {
    filetypes = { "css", "scss", "less" },
    parsers = { "css" },
    lsp = { { id = "cssls", package = "css-lsp", bin = "vscode-css-language-server" } },
    format = { { id = "prettier", package = "prettier", bin = "prettier" } },
}
