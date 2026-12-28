local cond = vim.fn.has("win32") == 0

return {
    { "nvim-neotest/nvim-nio", cond = cond, lazy = true },
    { "rcarriga/nvim-dap-ui", cond = cond, lazy = true, deps = { "nvim-nio" } },
    { "theHamsta/nvim-dap-virtual-text", cond = cond, lazy = true },
    { "mfussenegger/nvim-dap", cond = cond, lazy = true, deps = { "nvim-dap-ui", "nvim-dap-virtual-text" } },
}
