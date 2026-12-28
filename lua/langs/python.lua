local windows = vim.fn.has("win32") == 1

return {
    filetypes = { "python" },
    parsers = { "python", "ninja", "rst", "printf" },
    lsp = {
        { id = "pyrefly", package = "pyrefly", bin = "pyrefly" },
        { id = "ruff", package = "ruff", bin = "ruff" },
    },
    format = {
        { id = "ruff_fix", package = "ruff", bin = "ruff" },
        { id = "ruff_format", package = "ruff", bin = "ruff" },
        { id = "ruff_organize_imports", package = "ruff", bin = "ruff" },
    },
    lint = { { id = "ruff", package = "ruff", bin = "ruff" } },
    dap = windows and {} or { { id = "debugpy", package = "debugpy", bin = "debugpy-adapter" } },
    plugins = {
        {
            "benomahony/uv.nvim",
            event = "FileType python",
            config = function()
                require("uv").setup({ picker_integration = true, keymaps = { prefix = "<localleader>x" } })
            end,
        },
    },
}
