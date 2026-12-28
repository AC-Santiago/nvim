local windows = vim.fn.has("win32") == 1

return {
    filetypes = { "lua" },
    parsers = { "bash", "fish", "lua", "luadoc", "toml", "vim", "vimdoc", "yaml" },
    lsp = { { id = "lua_ls", package = "lua-language-server", bin = "lua-language-server" } },
    format = { { id = "stylua", package = "stylua", bin = "stylua" } },
    lint = windows and {} or { { id = "luacheck", bin = "luacheck" } },
}
