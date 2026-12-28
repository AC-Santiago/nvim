return {
    filetypes = { "python" },
    parsers = { "python", "ninja", "rst", "printf" },
    lsp = {
        {
            id = "pyrefly",
            package = "pyrefly",
            bin = "pyrefly",
            options = {
                settings = {
                    python = {
                        analysis = {
                            inlayHints = {
                                variableTypes = true,
                                callArgumentNames = "all",
                                functionReturnTypes = true,
                                genericTypes = true,
                                pytestParameters = true,
                            },
                            autoSearchPaths = true,
                            useLibraryCodeForTypes = true,
                            autoImportCompletions = true,
                            diagnosticMode = "workspace",
                        },
                    },
                },
            },
        },
        {
            id = "ruff",
            package = "ruff",
            bin = "ruff",
            options = {
                on_attach = function(client)
                    client.server_capabilities.hoverProvider = false
                end,
                trace = "messages",
                init_options = {
                    settings = {
                        logLevel = "warn",
                        lint = { preview = true },
                        format = { preview = true },
                        args = { "--ignore", "F821", "--ignore", "E402", "--ignore", "E722", "--ignore", "E712" },
                    },
                },
            },
        },
    },
    format = {
        { id = "ruff_fix", package = "ruff", bin = "ruff" },
        { id = "ruff_format", package = "ruff", bin = "ruff" },
        { id = "ruff_organize_imports", package = "ruff", bin = "ruff" },
    },
    lint = {
        {
            id = "ruff",
            package = "ruff",
            bin = "ruff",
            options = { root_markers = { "pyproject.toml", "ruff.toml", ".ruff.toml" } },
        },
    },
    dap = { { id = "debugpy", package = "debugpy", bin = "debugpy-adapter" } },
    plugins = {
        {
            "benomahony/uv.nvim",
            event = "FileType python",
            config = function()
                require("uv").setup({
                    -- En Windows antepone "/bin:" al PATH y lo corrompe.
                    auto_activate_venv = vim.fn.has("win32") == 0,
                    picker_integration = true,
                    keymaps = { prefix = "<localleader>x" },
                })
            end,
        },
    },
}
