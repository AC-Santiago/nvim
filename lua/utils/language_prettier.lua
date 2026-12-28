---Declara Prettier con los argumentos comunes a los perfiles web.
---@param arguments string[]
---@param filetypes? string[]
return function(arguments, filetypes)
    return {
        id = "prettier",
        package = "prettier",
        bin = "prettier",
        filetypes = filetypes,
        options = {
            prepend_args = vim.list_extend({ "--tab-width", "2", "--single-quote", "--end-of-line", "lf" }, arguments),
        },
    }
end
