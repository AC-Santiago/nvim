vim.g.rustaceanvim = function()
    -- rustaceanvim solo ofrece depurar si nvim-dap ya está cargado.
    require("pack").load("nvim-dap")
    return {
        tools = {
            code_actions = { ui_select_fallback = true },
            test_executor = "background",
            float_win_config = {
                auto_focus = true,
                width = math.floor(vim.o.columns * 0.8),
                height = math.floor(vim.o.lines * 0.8),
            },
        },
        server = {
            default_settings = {
                ["rust-analyzer"] = {
                    cargo = { features = "all" },
                    procMacro = {
                        ignored = {
                            ["async-trait"] = { "async_trait" },
                            ["napi-derive"] = { "napi" },
                            ["async-recursion"] = { "async_recursion" },
                        },
                    },
                    diagnostics = { experimental = { enable = true } },
                },
            },
        },
    }
end
