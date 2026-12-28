local cond = vim.fn.has("win32") == 0

local function key(suffix, desc, action)
    local run = type(action) == "function" and action or function()
        require("dap")[action]()
    end
    return { "<localleader>d" .. suffix, run, desc = desc }
end

local function conditional_breakpoint()
    require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
end

local function run_with_args()
    require("dap").continue({
        before = function(config)
            local args = require("dap.utils").splitstr(vim.fn.input("DAP Args: "))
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
            { "<localleader>d", "", desc = "+debug", mode = { "n", "v" } },
            key("B", "Breakpoint Condition", conditional_breakpoint),
            key("b", "Toggle Breakpoint", "toggle_breakpoint"),
            key("c", "Continue", "continue"),
            key("a", "Run with Args", run_with_args),
            key("C", "Run to Cursor", "run_to_cursor"),
            key("g", "Go to Line (No Execute)", "goto_"),
            key("i", "Step Into", "step_into"),
            key("j", "Down", "down"),
            key("k", "Up", "up"),
            key("l", "Run Last", "run_last"),
            key("o", "Step Out", "step_out"),
            key("O", "Step Over", "step_over"),
            key("p", "Pause", "pause"),
            key("r", "Toggle REPL", function()
                require("dap").repl.toggle()
            end),
            key("s", "Session", "session"),
            key("t", "Terminate", "terminate"),
            key("w", "Widgets", function()
                require("dap.ui.widgets").hover()
            end),
        },
        config = function()
            require("configs.dap")
        end,
    },
}
