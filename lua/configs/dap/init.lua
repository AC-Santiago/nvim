-- nvim-dap coloca signos con sign_place y respeta los definidos antes de cargarlo.
for name, text in pairs({
    DapBreakpoint = "🛑",
    DapStopped = "▶",
    DapBreakpointRejected = "🚫",
    DapBreakpointCondition = "❓",
    DapLogPoint = "💬",
}) do
    vim.fn.sign_define(name, { text = text })
end

local dap, dapui = require("dap"), require("dapui")

require("nvim-dap-virtual-text").setup()
dapui.setup({
    icons = { expanded = "🞃", collapsed = "🞂", current_frame = "→" },
    floating = { max_height = 0.8, max_width = 0.8, border = "rounded" },
})

dap.listeners.after.event_initialized.dapui = function()
    dapui.open()
end
for _, event in ipairs({ "event_terminated", "event_exited" }) do
    dap.listeners.before[event].dapui = function()
        dapui.close()
    end
end

for _, language in ipairs(require("configs.languages").active()) do
    if #vim.api.nvim_get_runtime_file(("lua/configs/dap/%s.lua"):format(language), false) > 0 then
        require("configs.dap." .. language)
    end
end
