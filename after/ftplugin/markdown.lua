if vim.env.NVIM_APPNAME == "nvim-docs" then
    require("profiles.docs").prose()
    return
end

vim.opt_local.spell = true
vim.opt_local.spelllang = "es"
vim.opt_local.conceallevel = 2
