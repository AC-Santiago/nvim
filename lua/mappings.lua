local map = vim.keymap.set

for key, move in pairs({
    h = { "<Left>", "izquierda" },
    j = { "<Down>", "abajo" },
    k = { "<Up>", "arriba" },
    l = { "<Right>", "derecha" },
}) do
    map("i", "<C-" .. key .. ">", move[1], { desc = "Cursor: " .. move[2] })
    map("n", "<C-" .. key .. ">", "<C-w>" .. key, { desc = "Ventana: " .. move[2] })
end

map("i", "<C-b>", "<Esc>^i", { desc = "Ir al inicio de la línea" })
map("i", "<C-e>", "<End>", { desc = "Ir al final de la línea" })
map("i", "jk", "<Esc>", { desc = "Salir a modo normal" })
map("n", ";", ":", { desc = "Línea de comandos" })
map("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Limpiar resaltado de búsqueda" })
map("n", "<C-s>", "<cmd>write<CR>", { desc = "Guardar archivo" })
map("n", "<C-c>", "<cmd>%yank +<CR>", { desc = "Copiar todo el archivo" })
map("n", "<leader>n", "<cmd>set number!<CR>", { desc = "Alternar números de línea" })
map("n", "<leader>rn", "<cmd>set relativenumber!<CR>", { desc = "Alternar números relativos" })
map("n", "<leader>/", "gcc", { desc = "Comentar línea", remap = true })
map("x", "<leader>/", "gc", { desc = "Comentar selección", remap = true })
map("n", "<leader>fm", function()
    require("pack").load("conform.nvim")
    require("conform").format({ lsp_format = "fallback" })
end, { desc = "Formatear archivo" })

map({ "n", "x" }, "<C-S-v>", '"+P', { desc = "Pegar del portapapeles" })
map({ "!", "t" }, "<C-S-v>", function()
    vim.api.nvim_paste(vim.fn.getreg("+"), true, -1)
end, { desc = "Pegar del portapapeles" })
if vim.g.neovide then
    map("x", "<C-S-c>", '"+y', { desc = "Copiar al portapapeles" })
end
for key, factor in pairs({ ["<C-=>"] = 1.25, ["<C-->"] = 1 / 1.25 }) do
    map("n", key, function()
        vim.g.neovide_scale_factor = vim.g.neovide_scale_factor * factor
    end, { desc = (factor > 1 and "Aumentar" or "Reducir") .. " fuente (Neovide)" })
end

map({ "n", "i" }, "<C-y>", function()
    if package.loaded.sidekick and require("sidekick").nes_jump_or_apply() then
        return
    end
    local inserting = vim.api.nvim_get_mode().mode:find("^i")
    if inserting and (vim.lsp.inline_completion.get() or require("blink.cmp").select_and_accept()) then
        return
    end
    return "<C-y>"
end, { desc = "Aceptar sugerencia (NES, Copilot o menú)", expr = true })

map("n", "<leader>b", "<cmd>enew<CR>", { desc = "Nuevo búfer" })
map("n", "<Tab>", "<cmd>bnext<CR>", { desc = "Búfer siguiente" })
map("n", "<S-Tab>", "<cmd>bprevious<CR>", { desc = "Búfer anterior" })
map("n", "<leader>x", function()
    if vim.bo.buftype == "terminal" then
        -- Snacks.bufdelete mataría el proceso; oculta sigue disponible en <leader>pt.
        if vim.bo.buflisted or not pcall(vim.cmd.hide) then
            vim.cmd("set nobuflisted | enew")
        end
    elseif vim.bo.filetype == "oil" and vim.bo.modified then
        -- Oil guarda de forma asíncrona: cerrar antes perdería los cambios.
        require("oil").save({}, function(err)
            if not err then
                Snacks.bufdelete()
            elseif err ~= "Canceled" then
                vim.notify(err, vim.log.levels.ERROR)
            end
        end)
    else
        Snacks.bufdelete()
    end
end, { desc = "Cerrar búfer" })

local function toggle_explorer()
    -- Dentro de la lista, <C-n> bajaría una línea en vez de cerrarla.
    Snacks.explorer({ win = { list = { keys = { ["<C-n>"] = "close" } } } })
end
map("n", "<C-n>", toggle_explorer, { desc = "Alternar explorador" })
map("n", "<localleader>e", toggle_explorer, { desc = "Alternar explorador" })
map("n", "<leader>e", function()
    local explorer = Snacks.picker.get({ source = "explorer" })[1]
    if explorer then
        explorer:focus()
    else
        toggle_explorer()
    end
end, { desc = "Enfocar explorador" })
map("n", "-", "<cmd>Oil<CR>", { desc = "Abrir carpeta contenedora (Oil)" })

local function config_files(directory)
    local cwd = vim.fs.joinpath(vim.fn.stdpath("config"), directory)
    return {
        cwd = cwd,
        actions = {
            create = function(picker)
                local file = vim.fs.joinpath(cwd, picker.input:get() .. ".lua")
                picker:close()
                vim.cmd.edit({ args = { file }, magic = { file = false, bar = false } })
            end,
        },
        win = { input = { keys = { ["<C-y>"] = { "create", mode = "i" } } } },
    }
end

local terminals_only = {
    title = "Terminales",
    hidden = true,
    filter = {
        filter = function(item)
            return item.buftype == "terminal"
        end,
    },
}

local pickers = {
    { "<leader><space>", "smart", "Búsqueda inteligente de archivos" },
    { "<leader>ff", "files", "Buscar archivos" },
    { "<leader>fa", "files", "Buscar todos los archivos", { hidden = true, ignored = true, follow = true } },
    { "<leader>fg", "git_files", "Buscar archivos de Git" },
    { "<leader>fo", "recent", "Archivos recientes" },
    { "<leader>fb", "buffers", "Búferes abiertos" },
    { "<leader>fw", "grep", "Buscar texto" },
    { "<leader>fz", "lines", "Buscar en el búfer" },
    { "<leader>fh", "help", "Buscar en la ayuda" },
    { "<leader>fp", "files", "Plugins de la configuración", config_files("lua/plugins") },
    { "<leader>fc", "files", "Archivos de la configuración", config_files("lua") },
    { "<leader>ma", "marks", "Marcas" },
    { "<leader>pt", "buffers", "Terminales abiertas", terminals_only },
    { "<leader>th", "colorschemes", "Temas" },
    { "<leader>ch", "keymaps", "Atajos de teclado" },
    { "<leader>cm", "git_log", "Commits de Git" },
    { "<leader>gt", "git_status", "Estado de Git" },
    { "<leader>gb", "git_branches", "Ramas de Git" },
    { "<leader>gd", "git_diff", "Cambios de Git por hunk" },
    { "<leader>gf", "git_log_file", "Historial del archivo" },
    { "<leader>gL", "git_log_line", "Historial de la línea" },
    { "<leader>gS", "git_stash", "Stash de Git" },
    { "<leader>gi", "gh_issue", "Issues abiertos de GitHub" },
    { "<leader>gI", "gh_issue", "Todos los issues de GitHub", { state = "all" } },
    { "<leader>gp", "gh_pr", "Pull requests abiertos" },
    { "<leader>gP", "gh_pr", "Todos los pull requests", { state = "all" } },
    { "<leader>sw", "grep_word", "Buscar palabra o selección", mode = { "n", "x" } },
    { "<leader>sB", "grep_buffers", "Buscar texto en los búferes abiertos" },
    { '<leader>s"', "registers", "Registros" },
    { "<leader>s/", "search_history", "Historial de búsquedas" },
    { "<leader>sa", "autocmds", "Autocomandos" },
    { "<leader>sc", "command_history", "Historial de comandos" },
    { "<leader>sC", "commands", "Comandos" },
    { "<leader>sd", "diagnostics", "Diagnósticos" },
    { "<leader>sD", "diagnostics_buffer", "Diagnósticos del búfer" },
    { "<leader>sH", "highlights", "Grupos de resaltado" },
    { "<leader>si", "icons", "Iconos" },
    { "<leader>sj", "jumps", "Saltos" },
    { "<leader>sl", "loclist", "Lista de ubicaciones" },
    { "<leader>sM", "man", "Páginas de manual" },
    { "<leader>sq", "qflist", "Lista quickfix" },
    { "<leader>sR", "resume", "Reabrir la última búsqueda" },
    { "<leader>su", "undo", "Historial de deshacer" },
    { "<leader>snt", "notifications", "Buscar en las notificaciones" },
}
for _, item in ipairs(pickers) do
    local lhs, source, desc, opts = unpack(item, 1, 4)
    map(item.mode or "n", lhs, function()
        Snacks.picker[source](opts)
    end, { desc = desc })
end

map("n", "<leader>ds", vim.diagnostic.setloclist, { desc = "Diagnósticos en la lista de ubicaciones" })
map("n", "<leader>snl", "<cmd>1messages<CR>", { desc = "Último mensaje" })
map("n", "<leader>sna", "<cmd>messages<CR>", { desc = "Todos los mensajes" })
map("n", "<leader>snh", function()
    Snacks.notifier.show_history()
end, { desc = "Historial de notificaciones" })
map("n", "<leader>snd", function()
    Snacks.notifier.hide()
end, { desc = "Descartar notificaciones" })

local function git(...)
    local command = { "git", ... }
    local title = table.concat(command, " ")
    vim.notify("En curso…", vim.log.levels.INFO, { title = title })
    vim.system(command, {
        cwd = vim.fs.root(0, ".git") or vim.fn.getcwd(),
        -- Sin terminal, git esperaría para siempre a que alguien escriba las credenciales.
        env = { GIT_TERMINAL_PROMPT = "0" },
        text = true,
    }, function(result)
        vim.schedule(function()
            local output = vim.trim(result.stdout .. result.stderr)
            local level = result.code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR
            vim.notify(output ~= "" and output or "Sin novedades", level, { title = title })
            vim.cmd.checktime()
        end)
    end)
end
map("n", "<leader>ga", function()
    git("fetch", "--all", "--prune")
end, { desc = "Git fetch de todos los remotos" })
map("n", "<leader>gl", function()
    git("pull")
end, { desc = "Git pull" })
map("n", "<leader>lg", function()
    Snacks.lazygit()
end, { desc = "LazyGit" })
map({ "n", "x" }, "<leader>gB", function()
    Snacks.gitbrowse()
end, { desc = "Abrir en el navegador" })

local terminals = {}
local function open_terminal(win)
    local shell = vim.fn.has("win32") == 1 and require("utils.windows_shell")() or nil
    return Snacks.terminal.open(nil, { win = win, shell = shell })
end
for key, terminal in pairs({
    h = { "horizontal", { position = "bottom", height = 0.3 } },
    v = { "vertical", { position = "right", width = 0.2 } },
    i = { "flotante", { position = "float", width = 0.5, height = 0.4 } },
}) do
    local name, win = unpack(terminal)
    if key ~= "i" then
        map("n", "<leader>" .. key, function()
            open_terminal(win)
        end, { desc = "Nueva terminal " .. name })
    end
    map({ "n", "t" }, "<A-" .. key .. ">", function()
        if terminals[key] and terminals[key]:buf_valid() then
            terminals[key]:toggle()
        else
            terminals[key] = open_terminal(win)
        end
    end, { desc = "Alternar terminal " .. name })
end
map("t", "<C-x>", [[<C-\><C-n>]], { desc = "Salir del modo terminal" })

map("n", "<leader>qs", function()
    require("utils.session").restore()
end, { desc = "Recuperar la sesión de la carpeta" })
map("n", "<leader>z", function()
    Snacks.zen()
end, { desc = "Modo zen" })
map("n", "<leader>Z", function()
    Snacks.zen.zoom()
end, { desc = "Ampliar ventana" })
map("n", "<leader>.", function()
    Snacks.scratch()
end, { desc = "Alternar borrador" })
map("n", "<leader>S", function()
    Snacks.scratch.select()
end, { desc = "Elegir borrador" })
map("n", "<leader>cR", function()
    Snacks.rename.rename_file()
end, { desc = "Renombrar archivo" })
map("n", "<leader>N", "<cmd>help news<CR>", { desc = "Novedades de Neovim" })
for lhs, step in pairs({ ["]]"] = 1, ["[["] = -1 }) do
    map("n", lhs, function()
        Snacks.words.jump(step * vim.v.count1)
    end, { desc = step > 0 and "Referencia siguiente" or "Referencia anterior" })
end

for _, item in ipairs({
    { "v", "choose", "Elegir vault: local o servidor" },
    { "n", "new", "Nota nueva" },
    { "o", "open_app", "Abrir en la aplicación" },
    { "s", "search", "Buscar en las notas" },
    { "q", "switch", "Cambiar de nota" },
    { "t", "daily", "Nota de hoy", 0 },
    { "y", "daily", "Nota de ayer", -1 },
    { "m", "daily", "Nota de mañana", 1 },
    { "b", "backlinks", "Notas que enlazan a esta" },
    { "l", "links", "Enlaces de la nota" },
    { "g", "tags", "Buscar por etiqueta" },
    { "c", "toggle_checkbox", "Alternar casilla" },
    { "p", "paste_image", "Pegar imagen" },
    { "T", "insert_template", "Insertar plantilla" },
    { "r", "rename", "Renombrar nota" },
    { "e", "extract", "Extraer a una nota nueva", mode = "x" },
    { "k", "link", "Enlazar a una nota", mode = "x" },
    { "K", "link_new", "Enlazar a una nota nueva", mode = "x" },
}) do
    local key, action, desc, argument = unpack(item, 1, 4)
    map(item.mode or "n", "<leader>o" .. key, function()
        require("zennotes")[action](argument)
    end, { desc = "ZenNotes: " .. desc })
end

map("n", "<leader>wK", "<cmd>WhichKey<CR>", { desc = "Mostrar todos los atajos" })
map("n", "<leader>wk", function()
    vim.cmd("WhichKey " .. vim.fn.input("WhichKey: "))
end, { desc = "Consultar un atajo" })

local function toggle_inlay_hints()
    local enabled = not vim.lsp.inlay_hint.is_enabled()
    vim.lsp.inlay_hint.enable(enabled)
    vim.notify("Pistas de tipos " .. (enabled and "activadas" or "desactivadas"))
end

vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(event)
        local lsp = vim.lsp.buf
        for _, item in ipairs({
            { "gd", lsp.definition, "Ir a la definición" },
            { "gD", lsp.declaration, "Ir a la declaración" },
            { "gr", lsp.references, "Referencias" },
            { "gi", lsp.implementation, "Implementaciones" },
            { "gai", "<cmd>lua Snacks.picker.lsp_incoming_calls()<CR>", "Llamadas entrantes" },
            { "gao", "<cmd>lua Snacks.picker.lsp_outgoing_calls()<CR>", "Llamadas salientes" },
            { "<leader>D", lsp.type_definition, "Definición del tipo" },
            { "<leader>ra", lsp.rename, "Renombrar símbolo" },
            { "<leader>ca", lsp.code_action, "Acciones de código", mode = { "n", "x" } },
            { "<leader>sh", lsp.signature_help, "Ayuda de firma" },
            { "<leader>ss", "<cmd>lua Snacks.picker.lsp_symbols()<CR>", "Símbolos del archivo" },
            { "<leader>sS", "<cmd>lua Snacks.picker.lsp_workspace_symbols()<CR>", "Símbolos del proyecto" },
            { "<leader>ih", toggle_inlay_hints, "Alternar pistas de tipos" },
            { "<leader>wa", lsp.add_workspace_folder, "Agregar carpeta al proyecto" },
            { "<leader>wr", lsp.remove_workspace_folder, "Quitar carpeta del proyecto" },
            { "<leader>wl", "<cmd>lua vim.print(vim.lsp.buf.list_workspace_folders())<CR>", "Carpetas del proyecto" },
        }) do
            map(item.mode or "n", item[1], item[2], { buf = event.buf, desc = item[3] })
        end
    end,
})

-- Al final: necesita Snacks ya cargado, y sin él no se pierde ningún otro atajo.
local toggle = Snacks.toggle
toggle.option("spell", { name = "ortografía" }):map("<leader>us")
toggle.option("wrap", { name = "ajuste de línea" }):map("<leader>uw")
toggle.option("conceallevel", { off = 0, on = 2, name = "ocultamiento" }):map("<leader>uc")
toggle
    .new({
        name = "formato al guardar",
        get = function()
            return vim.g.format_on_save ~= false
        end,
        set = function(state)
            vim.g.format_on_save = state
        end,
    })
    :map("<leader>uf")
toggle.diagnostics({ name = "diagnósticos" }):map("<leader>ud")
toggle.treesitter({ name = "treesitter" }):map("<leader>uT")
toggle.indent():map("<leader>ug")
toggle.dim():map("<leader>uD")
