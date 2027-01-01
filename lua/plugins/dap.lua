local cond = vim.fn.has("win32") == 0

local function key(suffix, desc, action)
    local run = type(action) == "function" and action or function()
        require("dap")[action]()
    end
    return { "<localleader>d" .. suffix, run, desc = desc }
end

local function conditional_breakpoint()
    require("dap").set_breakpoint(vim.fn.input("Condición: "))
end

local function run_with_args()
    require("dap").continue({
        before = function(config)
            local args = require("dap.utils").splitstr(vim.fn.input("Argumentos: "))
            return vim.tbl_extend("force", config, { args = args })
        end,
    })
end

return {
    { "nvim-neotest/nvim-nio", cond = cond, lazy = true },
    { "rcarriga/nvim-dap-ui", cond = cond, lazy = true, deps = { "nvim-nio" } },
    { "theHamsta/nvim-dap-virtual-text", cond = cond, lazy = true },
    {
        "mfussenegger/nvim-dap",
        cond = cond,
        deps = { "nvim-dap-ui", "nvim-dap-virtual-text" },
        cmd = { "DapContinue", "DapNew", "DapToggleBreakpoint", "DapToggleRepl", "DapShowLog" },
        keys = {
            { "<localleader>d", "", desc = "Depuración", mode = { "n", "v" } },
            key("B", "Punto de interrupción condicional", conditional_breakpoint),
            key("b", "Alternar punto de interrupción", "toggle_breakpoint"),
            key("c", "Iniciar o continuar", "continue"),
            key("a", "Iniciar con argumentos", run_with_args),
            key("C", "Continuar hasta el cursor", "run_to_cursor"),
            key("g", "Saltar a la línea sin ejecutar", "goto_"),
            key("i", "Entrar en la función", "step_into"),
            key("j", "Bajar en la pila", "down"),
            key("k", "Subir en la pila", "up"),
            key("l", "Repetir la última sesión", "run_last"),
            key("o", "Salir de la función", "step_out"),
            key("O", "Pasar a la línea siguiente", "step_over"),
            key("p", "Pausar", "pause"),
            key("r", "Alternar la consola", function()
                require("dap").repl.toggle()
            end),
            key("s", "Sesión actual", "session"),
            key("t", "Terminar", "terminate"),
            key("w", "Valor bajo el cursor", function()
                require("dap.ui.widgets").hover()
            end),
        },
        config = function()
            require("configs.dap")
        end,
    },
}
