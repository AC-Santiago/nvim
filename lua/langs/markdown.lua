local obsidian = require("configs.obsidian")

return {
    filetypes = { "markdown" },
    parsers = { "markdown", "markdown_inline" },
    lsp = {
        {
            id = "markdown_oxide",
            package = "markdown-oxide",
            bin = "markdown-oxide",
            options = {
                root_markers = { ".moxide.toml", ".obsidian", ".git" },
                capabilities = { workspace = { didChangeWatchedFiles = { dynamicRegistration = true } } },
            },
        },
    },
    format = {
        {
            id = "dprint",
            package = "dprint",
            bin = "dprint",
            options = {
                require_cwd = true,
                cwd = function(_, context)
                    return vim.fs.root(context.dirname, "dprint.json")
                end,
            },
        },
    },
    plugins = {
        {
            "OXY2DEV/markview.nvim",
            config = function()
                vim.api.nvim_create_autocmd("User", {
                    pattern = { "MarkviewAttach", "MarkviewEnable" },
                    desc = "Evitar que el ocultamiento pase a otros archivos de la ventana",
                    callback = function()
                        vim.go.conceallevel = 0
                    end,
                })
            end,
        },
        {
            "obsidian-nvim/obsidian.nvim",
            cond = vim.fn.isdirectory(obsidian.vault) == 1,
            version = vim.version.range("*"),
            event = "FileType markdown",
            cmd = "Obsidian",
            keys = obsidian.keys,
            config = obsidian.setup,
        },
    },
}
