if vim.env.NVIM_APPNAME == "nvim-docs" then
    local docs = require("profiles.docs")
    docs.prose()
    local buffer = vim.api.nvim_get_current_buf()
    local function preview()
        docs.typst_preview(buffer)
    end
    vim.api.nvim_buf_create_user_command(buffer, "TypstPreview", preview, { desc = "Vista previa PDF de Typst" })
    vim.keymap.set("n", "<leader>tp", preview, { buffer = buffer, desc = "Vista previa PDF de Typst" })
    vim.b.undo_ftplugin = vim.b.undo_ftplugin
        .. "\nsilent! delcommand -buffer TypstPreview | silent! nunmap <buffer> <leader>tp"
    return
end

vim.opt.spell = true
vim.opt.spelllang = "es"

require("configs.treesitter").start()
