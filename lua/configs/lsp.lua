vim.diagnostic.config({
    underline = false,
    severity_sort = true,
    virtual_lines = { current_line = true },
    signs = {
        text = {
            [vim.diagnostic.severity.ERROR] = " ",
            [vim.diagnostic.severity.WARN] = " ",
            [vim.diagnostic.severity.HINT] = " ",
            [vim.diagnostic.severity.INFO] = " ",
        },
    },
})

vim.lsp.config("*", {
    on_init = function(client)
        client.server_capabilities.semanticTokensProvider = nil
    end,
})

local language_lsp = require("utils.language_lsp")
language_lsp.refresh()
return language_lsp
