---Ruta verificada del adaptador de depuración de un lenguaje; avisa si no se puede usar.
---@param language string
---@return string?
return function(language)
    local tool = require("configs.languages").get_config(language).dap[1]
    local command, reason = require("utils.language_tools").command(tool)
    if not command then
        vim.notify(tool.id .. ": " .. reason .. ". Revisa :LanguageToolsInstall.", vim.log.levels.ERROR)
    end
    return command
end
