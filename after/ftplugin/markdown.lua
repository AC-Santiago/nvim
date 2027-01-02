if vim.env.NVIM_APPNAME == "nvim-docs" then
    require("profiles.docs").prose()
    return
end

vim.opt_local.spell = true
-- Las notas mezclan los dos idiomas.
local note = vim.startswith(vim.api.nvim_buf_get_name(0), "zennotes://") or vim.fs.root(0, ".moxide.toml")
vim.opt_local.spelllang = note and "es,en" or "es"
vim.opt_local.conceallevel = 2
