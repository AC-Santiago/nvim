local M = {}
local api = vim.api
local theme_file = vim.fs.joinpath(vim.fn.stdpath("data"), "theme.txt")

local function restore_theme()
    local file = io.open(theme_file)
    local saved = file and vim.trim(file:read("*a")) or ""
    if file then
        file:close()
    end
    if saved == "" or not pcall(vim.cmd.colorscheme, saved) then
        vim.cmd.colorscheme("toby")
    end
end

local function save_theme(event)
    -- El selector aplica cada tema que recorre; solo se guarda el confirmado.
    if #Snacks.picker.get({ source = "colorschemes", tab = false }) == 0 then
        vim.fn.writefile({ event.match }, theme_file)
    end
end

local function report_lsp_progress(event)
    local value = event.data.params.value
    api.nvim_echo({ { value.message or value.title or "" } }, false, {
        id = "lsp." .. event.data.client_id .. "." .. event.data.params.token,
        kind = "progress",
        source = "vim.lsp",
        title = value.title,
        status = value.kind == "end" and "success" or "running",
        percent = value.percentage,
    })
end

function M.setup()
    -- Interfaz experimental: si cambia, se queda la clásica.
    pcall(function()
        require("vim._core.ui2").enable()
    end)
    vim.opt.messagesopt:remove("progress:c")

    restore_theme()
    vim.o.showtabline = 2
    vim.o.tabline = "%!v:lua.require'ui.tabline'.render()"
    vim.o.statusline = "%!v:lua.require'ui.statusline'.render()"

    local group = api.nvim_create_augroup("ui", {})
    api.nvim_create_autocmd("ColorScheme", { group = group, callback = save_theme })
    api.nvim_create_autocmd("LspProgress", {
        group = group,
        pattern = { "begin", "report", "end" },
        callback = report_lsp_progress,
    })
    api.nvim_create_autocmd("Progress", { group = group, command = "redrawstatus" })
end

return M
