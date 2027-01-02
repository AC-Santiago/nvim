---Notas de ZenNotes en un vault local o en un servidor. Las locales son archivos normales;
---las del servidor se abren en los búferes de `zennotes.remote`.
local cli = require("zennotes.cli")
local template = require("zennotes.template")

local M = {}
-- shortcut: carpetas y nombre de las diarias fijos, porque `zn` no da los ajustes del vault; leerlos cuando los ofrezca.
local TEMPLATES, DAILY, DAILY_TITLE = "templates/", "daily", "%Y-%m-%d"
local namespace = vim.api.nvim_create_namespace("zennotes")

local function resume(thread, ...)
    local ok, failure = coroutine.resume(thread, ...)
    if not ok then
        error(debug.traceback(thread, failure), 0)
    end
end

---Ejecuta `action` en una corrutina: los pasos que esperan una respuesta se escriben seguidos, con `await`.
local function async(action)
    return function(...)
        resume(coroutine.create(action), ...)
    end
end

---@param start fun(done: fun(value: any))
local function await(start)
    local thread, waiting, value = coroutine.running(), false, nil
    start(function(result)
        if waiting then
            resume(thread, result)
        else
            value, thread = result, nil
        end
    end)
    if not thread then
        return value
    end
    waiting = true
    return coroutine.yield()
end

local function zn(vault, args, stdin)
    return await(function(done)
        cli.start(vault, args, stdin, done)
    end)
end

local function select(items, prompt, label)
    return await(function(done)
        vim.ui.select(items, { prompt = prompt, format_item = label }, done)
    end)
end

local function ask(prompt, default)
    local text = vim.trim(await(function(done)
        vim.ui.input({ prompt = prompt, default = default }, done)
    end) or "")
    return text ~= "" and text or nil
end

local function choose()
    local vault = select(cli.vaults(), "Vault de ZenNotes", function(vault)
        return vault.label .. (vault.name == vim.g.ZENNOTES_VAULT and " (en uso)" or "")
    end)
    -- ShaDa recuerda entre sesiones las variables globales en mayúsculas.
    vim.g.ZENNOTES_VAULT = vault and vault.name or vim.g.ZENNOTES_VAULT
    return vault
end

---Vault de las acciones que no parten de una nota. Pregunta la primera vez, si hay más de uno.
---@return zennotes.Vault?
local function active()
    local vaults = cli.vaults()
    if #vaults < 2 then
        return vaults[1]
    end
    return vim.iter(vaults):find(function(vault)
        return vault.name == vim.g.ZENNOTES_VAULT
    end) or choose()
end

---Vault y ruta de la nota abierta.
local function here()
    local vault, path = cli.locate(0)
    if not vault then
        cli.warn("Abre antes una nota de ZenNotes.")
    end
    return vault, path
end

local function open(vault, path, cursor)
    vim.cmd.edit({ args = { vault.prefix .. path }, magic = { file = false, bar = false } })
    if cursor then
        cursor[1] = math.min(cursor[1], vim.api.nvim_buf_line_count(0))
        vim.api.nvim_win_set_cursor(0, cursor)
    end
end

local function format(item)
    local folder = vim.fs.dirname(item.note.path)
    return {
        { item.note.title, "SnacksPickerFile" },
        { folder ~= "." and "  " .. folder or "", "SnacksPickerDir" },
        { item.note.lineText and "  " .. item.note.lineText or "", "SnacksPickerComment" },
    }
end

---Leer del servidor tarda: la vista previa no espera, y cancela la lectura anterior.
local function remote_preview(vault)
    local job
    return function(ctx)
        if job and not job:is_closing() then
            job:kill("sigterm")
        end
        ctx.preview:reset()
        ctx.preview:set_title(ctx.item.note.title)
        job = cli.start(vault, { "read", "--path=" .. ctx.item.note.path }, nil, function(note)
            if note and not ctx.picker.closed and ctx.picker:current() == ctx.item then
                ctx.preview:set_lines(vim.split(note.body, "\n"))
                ctx.preview:highlight({ ft = "markdown" })
                ctx.preview:loc()
            end
        end)
    end
end

---@param vault zennotes.Vault
---@param title string
---@param source table[]|fun(query: string): string[] Notas, o los argumentos de `zn` para lo que se va escribiendo
---@param opts? { pattern?: string, confirm?: fun(note: table) } Sin `confirm`, abre la nota
local function pick(vault, title, source, opts)
    opts = opts or {}
    local function item(note)
        local pos = note.lineNumber and { note.lineNumber, 0 }
        return { text = note.path, file = vault.prefix .. note.path, note = note, pos = pos }
    end
    local live = type(source) == "function"
    Snacks.picker({
        title = ("%s (%s)"):format(title, vault.place),
        pattern = opts.pattern,
        live = live,
        supports_live = live,
        finder = function(_, ctx)
            if not live then
                return vim.tbl_map(item, source)
            elseif ctx.filter.search == "" then
                return {}
            end
            return function(add)
                local notes
                local job = cli.start(vault, source(ctx.filter.search), nil, function(found)
                    notes = found or {}
                    ctx.async:resume()
                end)
                ctx.async:on("abort", function()
                    if not job:is_closing() then
                        job:kill("sigterm")
                    end
                end)
                ctx.async:suspend()
                vim.iter(notes):map(item):each(add)
            end
        end,
        format = format,
        preview = vault.place == "local" and "file" or remote_preview(vault),
        confirm = opts.confirm and function(picker, chosen)
            picker:close()
            if chosen then
                vim.schedule(function()
                    opts.confirm(chosen.note)
                end)
            end
        end,
    })
end

---El nombre de una nota es único en todo el vault: los enlaces no llevan carpeta.
local function is_taken(notes, title)
    local name = vim.fn.tolower((title:gsub('[\\/:%c*?"<>|]', "-"):gsub("%s+", " ")))
    local twin = vim.iter(notes):find(function(note)
        return vim.fn.tolower(note.title) == name
    end)
    if twin then
        cli.warn(("Ya existe «%s», en %s"):format(twin.title, twin.path))
    end
    return twin ~= nil
end

local function select_template(notes)
    local templates = vim.tbl_filter(function(note)
        return vim.startswith(note.path, TEMPLATES)
    end, notes)
    if #templates == 0 then
        cli.warn("Este vault no tiene notas en " .. TEMPLATES)
        return
    end
    table.sort(templates, function(a, b)
        return a.path < b.path
    end)
    return select(templates, "Plantilla", function(note)
        return note.path:sub(#TEMPLATES + 1, -4)
    end)
end

local function select_folder(vault)
    local folders = vim.tbl_filter(function(folder)
        return folder.folder == "inbox" and not vim.startswith(folder.subpath .. "/", TEMPLATES)
    end, zn(vault, { "folder", "list" }) or {})
    vim.list_extend(folders, { { folder = "quick", subpath = "" }, { folder = "inbox", subpath = "" } })
    -- Primero, la carpeta de la nota abierta.
    local current, path = cli.locate(0)
    for index, folder in ipairs(folders) do
        if current == vault and folder.folder == "inbox" and folder.subpath == vim.fs.dirname(path) then
            table.insert(folders, 1, table.remove(folders, index))
            break
        end
    end
    return select(folders, "Carpeta", function(folder)
        return folder.subpath ~= "" and folder.subpath or folder.folder == "quick" and "quick" or "Raíz del vault"
    end)
end

---@param source? string Ruta de la plantilla
---@param opts { time?: integer, content?: string, done?: fun(title: string) }
local function create(vault, folder, title, source, opts)
    local model = source and zn(vault, { "read", "--path=" .. source }) or { body = "# {{title}}\n\n{{cursor}}" }
    local body, cursor = template.render(model.body, title, opts.time or os.time(), opts.content)
    -- En dos pasos: `zn create` pondría el título delante del frontmatter y lo rompería.
    local note = zn(vault, {
        "create",
        "--title=" .. title,
        "--folder=" .. folder.folder,
        "--subpath=" .. folder.subpath,
    })
    if not note or not zn(vault, { "write", "--path=" .. note.path, "--body=-" }, body) then
        return
    end
    if opts.done then
        opts.done(note.title)
    end
    open(vault, note.path, cursor)
end

---@param opts { title?: string, content?: string, done?: fun(title: string) }
local function new(vault, opts)
    local notes = zn(vault, { "list", cli.ALL })
    local source = notes and select_template(notes)
    local title = source and ask("Título: ", opts.title)
    if not title or is_taken(notes, title) then
        return
    end
    local folder = select_folder(vault)
    if folder then
        create(vault, folder, title, source.path, opts)
    end
end

---Texto de la selección visual y función que lo reemplaza, aunque el búfer cambie mientras se elige la nota.
local function take_selection()
    local buffer, linewise = vim.api.nvim_get_current_buf(), vim.fn.mode() == "V"
    vim.cmd.normal({ vim.keycode("<Esc>"), bang = true })
    local first, last = vim.api.nvim_buf_get_mark(buffer, "<"), vim.api.nvim_buf_get_mark(buffer, ">")
    local line = vim.api.nvim_buf_get_lines(buffer, last[1] - 1, last[1], true)[1]
    local from, to = linewise and 0 or first[2], #line
    if not linewise and last[2] < #line then
        to = last[2] + 1 + vim.str_utf_end(line, last[2] + 1)
    end
    local text = vim.api.nvim_buf_get_text(buffer, first[1] - 1, from, last[1] - 1, to, {})
    local range = { end_row = last[1] - 1, end_col = to }
    local mark = vim.api.nvim_buf_set_extmark(buffer, namespace, first[1] - 1, from, range)
    return table.concat(text, "\n"),
        function(replacement)
            local found = vim.api.nvim_buf_get_extmark_by_id(buffer, namespace, mark, { details = true })
            local row, column, details = unpack(found)
            vim.api.nvim_buf_set_text(buffer, row, column, details.end_row, details.end_col, { replacement })
            vim.api.nvim_buf_del_extmark(buffer, namespace, mark)
        end
end

local function link(title, text)
    return title == text and ("[[%s]]"):format(title) or ("[[%s|%s]]"):format(title, text)
end

M.choose = async(function()
    cli.refresh()
    local vault = choose()
    if vault then
        vim.notify(vault.label, nil, { title = "ZenNotes" })
    end
end)

M.new = async(function()
    local vault = active()
    if vault then
        new(vault, {})
    end
end)

---@param offset integer Días desde hoy
M.daily = async(function(offset)
    local vault = active()
    local notes = vault and zn(vault, { "list", cli.ALL })
    if not notes then
        return
    end
    local date = os.date("*t")
    date.day = date.day + offset
    local time = os.time(date)
    local title = os.date(DAILY_TITLE, time)
    local has = {}
    for _, note in ipairs(notes) do
        has[note.path] = true
    end
    local path, source = ("%s/%s.md"):format(DAILY, title), TEMPLATES .. "daily.md"
    if has[path] then
        open(vault, path)
    else
        create(vault, { folder = "inbox", subpath = DAILY }, title, has[source] and source or nil, { time = time })
    end
end)

M.switch = async(function()
    local vault = active()
    local notes = vault and zn(vault, { "list", cli.ALL })
    if notes then
        pick(vault, "Notas", notes)
    end
end)

M.search = async(function()
    local vault = active()
    if vault then
        pick(vault, "Buscar en las notas", function(query)
            return { "search", "--query=" .. query, cli.ALL }
        end)
    end
end)

M.tags = async(function()
    local vault = active()
    local tags = vault and zn(vault, { "tag", "list" })
    local chosen = tags
        and select(tags, "Etiqueta", function(tag)
            return ("%s (%d)"):format(tag.tag, tag.count)
        end)
    local notes = chosen and zn(vault, { "tag", "find", "--tag=" .. chosen.tag, cli.ALL })
    if notes then
        pick(vault, "#" .. chosen.tag, notes)
    end
end)

M.backlinks = async(function()
    local vault, path = here()
    local notes = vault and zn(vault, { "backlinks", "--path=" .. path })
    if notes then
        pick(vault, "Notas que enlazan a esta", notes)
    end
end)

M.links = async(function()
    local vault, path = here()
    local notes = vault and zn(vault, { "list", cli.ALL })
    if not notes then
        return
    end
    local current = vim.iter(notes):find(function(note)
        return note.path == path
    end)
    local found = vim.iter(current and current.wikilinks or {}):map(function(target)
        return require("zennotes.remote").resolve(notes, target)
    end)
    pick(vault, "Enlaces de la nota", found:totable())
end)

M.rename = async(function()
    local vault, path = here()
    if not vault then
        return
    end
    local buffer = vim.api.nvim_get_current_buf()
    local old = vim.fs.basename(path):gsub("%.md$", "")
    local title = ask("Nombre nuevo: ", old)
    local notes = title and title ~= old and zn(vault, { "list", cli.ALL })
    -- Un cambio solo de mayúsculas no choca con ninguna otra nota.
    if not notes or vim.fn.tolower(title) ~= vim.fn.tolower(old) and is_taken(notes, title) then
        return
    end
    -- `zn` cambia el archivo, no el búfer.
    vim.cmd.update()
    local note = not vim.bo[buffer].modified and zn(vault, { "rename", "--path=" .. path, "--to=" .. title })
    if note then
        open(vault, note.path, vim.api.nvim_win_get_cursor(0))
        vim.api.nvim_buf_delete(buffer, {})
        vim.cmd.checktime() -- Otras notas abiertas pueden tener enlaces corregidos.
    end
end)

M.insert_template = async(function()
    local vault, path = here()
    local notes = vault and zn(vault, { "list", cli.ALL })
    local source = notes and select_template(notes)
    local model = source and zn(vault, { "read", "--path=" .. source.path })
    if not model then
        return
    end
    local title = vim.fs.basename(path):gsub("%.md$", "")
    local empty = vim.api.nvim_buf_line_count(0) == 1 and vim.api.nvim_get_current_line() == ""
    -- En una nota con texto, el frontmatter de la plantilla quedaría en medio.
    local body = empty and model.body or model.body:gsub("^%-%-%-\n.-\n%-%-%-\n+", "")
    local lines = vim.split((template.render(body, title, os.time()):gsub("\n$", "")), "\n")
    local row = vim.api.nvim_win_get_cursor(0)[1]
    vim.api.nvim_buf_set_lines(0, empty and 0 or row, row, true, lines)
end)

function M.toggle_checkbox()
    -- Los estados que reconoce ZenNotes: abierta, en curso, hecha, cancelada y pasada a otra nota.
    local following = { [" "] = "/", ["/"] = "x", x = "-", ["-"] = ">", [">"] = " " }
    local line = vim.api.nvim_get_current_line()
    local before, state, after = line:match("^(%s*[-*+] %[)(.)(%].*)$")
    if not before then
        before, state, after = line:match("^(%s*%d+[.)] %[)(.)(%].*)$")
    end
    if before then
        line = before .. (following[state:lower()] or " ") .. after
    else
        local marker, text = line:match("^(%s*[-*+] )(.*)$")
        if not marker then
            marker, text = line:match("^(%s*%d+[.)] )(.*)$")
        end
        if not marker then
            marker, text = line:match("^(%s*)(.*)$")
            marker = marker .. "- "
        end
        line = marker .. "[ ] " .. text
    end
    vim.api.nvim_set_current_line(line)
end

function M.paste_image()
    local vault = here()
    if not vault then
        return
    elseif vault.place ~= "local" then
        cli.warn("`zn` no sube imágenes al servidor.\nPégala en la copia local de la nota.")
        return
    end
    require("pack").load("img-clip.nvim")
    require("img-clip").paste_image({
        dir_path = vault.prefix .. "assets",
        file_name = "img-%Y%m%d%H%M%S",
        template = "![[$FILE_NAME]]",
    })
end

function M.open_app()
    local vault, path = here()
    if not vault then
        return
    elseif vault.place == "local" then
        vim.system(
            vim.list_extend({ "zn", "open", vault.prefix .. path }, vault.target),
            { text = true },
            vim.schedule_wrap(function(result)
                if result.code ~= 0 then
                    cli.warn(vim.trim(result.stderr .. result.stdout))
                end
            end)
        )
        return
    end
    local _, failure = vim.ui.open("zennotes://open?path=" .. vim.uri_encode(path, "rfc2396"))
    if failure then
        cli.warn(failure)
    end
end

M.extract = async(function()
    local vault = here()
    if vault then
        local text, replace = take_selection()
        new(vault, {
            content = text,
            done = function(title)
                replace(link(title, title))
            end,
        })
    end
end)

M.link_new = async(function()
    local vault = here()
    if vault then
        local text, replace = take_selection()
        new(vault, {
            title = text:gsub("%s+", " "),
            done = function(title)
                replace(link(title, text))
            end,
        })
    end
end)

M.link = async(function()
    local vault = here()
    local text, replace = take_selection()
    local notes = vault and zn(vault, { "list", cli.ALL })
    if notes then
        pick(vault, "Enlazar a", notes, {
            pattern = (text:gsub("%s+", " ")),
            confirm = function(note)
                replace(link(note.title, text))
            end,
        })
    end
end)

return M
