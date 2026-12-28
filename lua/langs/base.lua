local windows = vim.fn.has("win32") == 1

local lsp = {
    {
        id = "lua_ls",
        package = "lua-language-server",
        bin = "lua-language-server",
        options = {
            settings = {
                Lua = {
                    runtime = { version = "LuaJIT" },
                    completion = { callSnippet = "Replace" },
                    diagnostics = { enable = false },
                    hint = { enable = true, setType = true, semicolon = "All" },
                    workspace = {
                        checkThirdParty = false,
                        library = { vim.env.VIMRUNTIME .. "/lua", "${3rd}/luv/library", "${3rd}/love2d/library" },
                        maxPreload = 100000,
                        preloadFileSize = 10000,
                    },
                },
            },
        },
    },
}

if not windows then
    lsp[#lsp + 1] = {
        id = "copilot",
        package = "copilot-language-server",
        bin = "copilot-language-server",
        filetypes = {
            "python",
            "lua",
            "rust",
            "markdown",
            "toml",
            "javascript",
            "typescript",
            "typescriptreact",
            "javascriptreact",
            "html",
            "css",
            "json",
            "yaml",
            "sql",
        },
        options = { init_options = { copilot = { nextEditSuggestions = { enabled = true } } } },
    }
end

return {
    filetypes = { "lua" },
    parsers = { "bash", "fish", "lua", "luadoc", "toml", "vim", "vimdoc", "yaml" },
    lsp = lsp,
    format = { { id = "stylua", package = "stylua", bin = "stylua" } },
    lint = windows and {}
        or {
            {
                id = "luacheck",
                bin = "luacheck",
                options = {
                    args = { "--globals", "love", "vim", "--formatter", "plain", "--codes", "--ranges", "-" },
                    root_markers = { ".luacheckrc" },
                },
            },
        },
}
