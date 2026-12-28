local prettier = require("utils.language_prettier")

return {
    filetypes = { "html" },
    parsers = { "html" },
    lsp = {
        {
            id = "html",
            package = "html-lsp",
            bin = "vscode-html-language-server",
            options = {
                cmd = { "vscode-html-language-server", "--stdio" },
                settings = {
                    html = { format = { enable = true }, hover = { documentation = true }, validate = true },
                },
            },
        },
    },
    format = {
        prettier(
            { "--print-width", "120", "--html-whitespace-sensitivity", "css", "--bracket-same-line" },
            { "html", "xhtml" }
        ),
    },
    plugins = { { "brianhuster/live-preview.nvim", cmd = "LivePreview" } },
}
