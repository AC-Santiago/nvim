if vim.env.NVIM_APPNAME == "nvim-docs" then
    require("profiles.docs").setup()
    return
end

vim.loader.enable()
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Si una parte falla, las demás arrancan igual y el editor sirve para arreglarla.
for _, name in ipairs({ "options", "pack", "ui", "autocmds", "mappings" }) do
    local ok, failure = pcall(function()
        local module = require(name)
        if type(module) == "table" then
            module.setup()
        end
    end)
    if not ok then
        vim.notify(("Falló el arranque de %s: %s"):format(name, failure), vim.log.levels.WARN)
    end
end
