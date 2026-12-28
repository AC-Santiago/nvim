local windows = vim.fn.has("win32") == 1

return {
    filetypes = { "typst" },
    parsers = { "typst" },
    lsp = {
        {
            id = "tinymist",
            package = "tinymist",
            bin = "tinymist",
            options = {
                root_markers = { "typst.toml", ".git" },
                on_init = {}, -- conserva los tokens semánticos que el resto de servidores desactiva
            },
        },
    },
    format = {
        {
            id = "typstyle",
            package = "typstyle",
            bin = "typstyle",
            install = not windows,
            options = { root_markers = { "typst.toml" } },
        },
    },
    plugins = {
        {
            "chomosuke/typst-preview.nvim",
            cond = not windows,
            version = vim.version.range("1"),
            event = "FileType typst",
            config = function()
                require("typst-preview").setup({ dependencies_bin = { tinymist = "tinymist" } })
            end,
        },
    },
}
