if vim.env.NVIM_APPNAME == "nvim-docs" then
    require("profiles.docs").setup()
    return
end

vim.loader.enable()
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

require("options")
require("pack").setup()
require("ui").setup()
require("autocmds")
require("mappings")
