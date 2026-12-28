return {
    filetypes = { "html" },
    parsers = { "html" },
    lsp = { { id = "html", package = "html-lsp", bin = "vscode-html-language-server" } },
    format = { { id = "prettier", package = "prettier", bin = "prettier", filetypes = { "html", "xhtml" } } },
    plugins = { { "brianhuster/live-preview.nvim", cmd = "LivePreview" } },
}
