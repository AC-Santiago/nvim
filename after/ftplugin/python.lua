if vim.env.NVIM_APPNAME ~= "nvim-docs" then
    require("configs.treesitter").start()
end
