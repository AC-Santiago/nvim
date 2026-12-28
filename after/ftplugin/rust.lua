if vim.env.NVIM_APPNAME == "nvim-docs" or not require("configs.languages").is_enabled("rust") then
    return
end

for lhs, action in pairs({
    K = { { "hover", "actions" }, "Documentación y acciones" },
    ["<localleader>rh"] = { { "hover", "actions" }, "Documentación y acciones" },
    ["<localleader>roc"] = { "openDocs", "Abrir docs.rs" },
    ["<localleader>da"] = { "debuggables", "Depurar un objetivo" },
    ["<leader>tt"] = { "testables", "Ejecutar pruebas" },
    ["<localleader>rpm"] = { "parentModule", "Ir al módulo padre" },
    ["<localleader>rca"] = { "codeAction", "Acciones de código" },
    ["<localleader>rr"] = { "runnables", "Ejecutar un objetivo" },
    ["<localleader>rem"] = { "expandMacro", "Expandir macro" },
    ["<localleader>rj"] = { "joinLines", "Unir líneas" },
    ["<localleader>rd"] = { { "renderDiagnostic", "current" }, "Mostrar diagnóstico" },
    ["<localleader>ree"] = { { "explainError", "current" }, "Explicar error" },
    ["<localleader>rc"] = { "openCargo", "Abrir Cargo.toml" },
}) do
    vim.keymap.set("n", lhs, function()
        vim.cmd.RustLsp(action[1])
    end, { buf = 0, silent = true, desc = action[2] })
end
