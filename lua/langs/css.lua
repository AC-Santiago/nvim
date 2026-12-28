local prettier = require("utils.language_prettier")
local validation = { validate = true, lint = { unknownAtRules = "ignore" } }

return {
    filetypes = { "css", "scss", "less" },
    parsers = { "css" },
    lsp = {
        {
            id = "cssls",
            package = "css-lsp",
            bin = "vscode-css-language-server",
            options = {
                cmd = { "vscode-css-language-server", "--stdio" },
                settings = { css = validation, scss = validation, less = validation },
            },
        },
    },
    format = { prettier({ "--print-width", "80", "--bracket-spacing", "--semi" }) },
}
