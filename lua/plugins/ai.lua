local function cli(method, opts)
    return function()
        require("sidekick.cli")[method](opts)
    end
end

local function util(module, method)
    return function()
        require("utils." .. module)[method]()
    end
end

local installed = { filter = { installed = true } }

return {
    {
        "folke/sidekick.nvim",
        event = "LspAttach",
        keys = {
            { "<C-.>", cli("toggle", installed), desc = "IA: alternar CLI", mode = { "n", "t", "i", "x" } },
            { "<leader>aa", cli("toggle", installed), desc = "IA: alternar CLI" },
            { "<leader>as", cli("select", installed), desc = "IA: elegir CLI" },
            { "<leader>ad", cli("close"), desc = "IA: cerrar CLI" },
            { "<leader>at", cli("send", { msg = "{this}" }), desc = "IA: enviar esto", mode = { "n", "x" } },
            { "<leader>af", cli("send", { msg = "{file}" }), desc = "IA: enviar archivo" },
            { "<leader>av", cli("send", { msg = "{selection}" }), desc = "IA: enviar selección", mode = "x" },
            { "<leader>ap", cli("prompt"), desc = "IA: elegir prompt", mode = { "n", "x" } },
            { "<leader>ag", cli("toggle", { name = "gemini", focus = true }), desc = "IA: alternar Gemini" },
            { "<leader>ao", cli("toggle", { name = "opencode", focus = true }), desc = "IA: alternar OpenCode" },
            { "<leader>an", util("ai_cli", "add"), desc = "IA: agregar CLI propia" },
            { "<leader>ah", util("herdr", "send"), desc = "IA: enviar a herdr", mode = { "n", "x" } },
        },
        config = function()
            require("sidekick").setup({
                nes = { debounce = 100 },
                cli = { tools = require("utils.ai_cli").tools() },
            })
            vim.lsp.inline_completion.enable()
        end,
    },
}
