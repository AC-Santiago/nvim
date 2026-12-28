---Registro de Mason; el plugin es diferido y puede no estar cargado todavía.
return function()
    require("pack").load("mason.nvim")
    return require("mason-registry")
end
