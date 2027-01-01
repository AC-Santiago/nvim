local autocmd = vim.api.nvim_create_autocmd

autocmd("BufDelete", {
    desc = "Mostrar el tablero al cerrar el último búfer",
    callback = vim.schedule_wrap(function()
        local listed = vim.fn.getbufinfo({ buflisted = 1 })
        local last = listed[1]
        if #listed == 1 and last.name == "" and last.changed == 0 and last.bufnr == vim.api.nvim_get_current_buf() then
            Snacks.dashboard({ buf = last.bufnr, win = vim.api.nvim_get_current_win() })
        end
    end),
})

autocmd("LspAttach", {
    desc = "Dejar definiciones y referencias de Markdown a markdown-oxide",
    callback = function(event)
        local client = vim.lsp.get_client_by_id(event.data.client_id)
        if client and client.name == "obsidian-ls" then
            client.server_capabilities.definitionProvider = false
            client.server_capabilities.referencesProvider = false
        end
    end,
})

autocmd("BufReadPost", {
    desc = "Volver a la última posición del archivo",
    callback = function(event)
        -- Los mensajes de commit y los rebase siempre empiezan arriba.
        if not vim.wo.diff and not event.match:find("[/\\]%.git[/\\]") then
            pcall(vim.cmd.normal, { 'g`"', bang = true })
        end
    end,
})

autocmd("UIEnter", {
    desc = "Guardar la sesión de la carpeta al salir, salvo en modo headless",
    once = true,
    callback = function()
        autocmd("VimLeavePre", { callback = require("utils.session").save })
    end,
})
