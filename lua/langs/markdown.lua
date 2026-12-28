local obsidian = require("configs.obsidian")

return {
    filetypes = { "markdown" },
    parsers = { "markdown", "markdown_inline" },
    lsp = { { id = "markdown_oxide", package = "markdown-oxide", bin = "markdown-oxide" } },
    format = { { id = "dprint", package = "dprint", bin = "dprint" } },
    plugins = {
        { "OXY2DEV/markview.nvim" },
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
