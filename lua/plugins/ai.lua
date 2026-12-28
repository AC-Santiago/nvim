return {
    { "folke/sidekick.nvim", cond = vim.fn.has("win32") == 0, event = "LspAttach" },
}
