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

for event, action in pairs({ BufReadCmd = "read", BufWriteCmd = "write" }) do
    autocmd(event, {
        desc = "Abrir y guardar las notas de un servidor de ZenNotes",
        pattern = "zennotes://*",
        callback = function(args)
            require("zennotes.remote")[action](args.buf)
        end,
    })
end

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
