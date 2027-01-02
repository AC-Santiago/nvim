vim.opt.rtp:prepend(vim.fn.getcwd())
vim.o.swapfile = false

-- El resultado esperado es el que da el código de la app de ZenNotes 2.105.0.
local template = require("zennotes.template")
local time = os.time({ year = 2027, month = 1, day = 2, hour = 9, min = 5, sec = 7 })
local text, cursor = template.render(
    table.concat({
        'created: "{{date}}" {{ time }} {{week}}',
        "# {{title}}",
        "{{date:D/M/YY}} {{date:H hh HH:mm:ss}} {{date:[Semana] ww [de] yyyy}} {{date:YYYYMMDD}}{{date:}}",
        "{{otra}} {{ Title }} {{}} {{title} {{date:[sin cerrar}}",
        "- ñ{{cursor}} después{{ cursor }}",
    }, "\n"),
    "100% $1 %1",
    time
)
assert(vim.deep_equal(vim.split(text, "\n"), {
    'created: "2027-01-02" 09:05 53',
    "# 100% $1 %1",
    "2/1/27 H hh 09:05:07 Semana 53 de 2027 20270102",
    "{{otra}} {{ Title }} {{}} {{title} [sin cerrar",
    "- ñ después",
}))
assert(vim.deep_equal(cursor, { 5, 4 }))
assert(template.render("{{date:MMMM dddd MMM EEE}}", "", time) == os.date("%B %A %b %a", time))
assert(template.render("# {{title}}\n{{cursor}}\nfin", "a", time, "uno\ndos") == "# a\nuno\ndos\nfin")
assert(template.render("sin cursor\n", "a", time, "texto") == "sin cursor\ntexto")

-- Un `zn` de mentira: un vault local y un servidor con las mismas notas.
local root = vim.fs.normalize(vim.uv.fs_realpath(vim.fn.fnamemodify(vim.fn.tempname(), ":h"))) .. "/notas & 100%"
local frontmatter = "---\ntipo: permanente\ncreated: {{date}}\n---\n\n"
local notes = {
    ["Área/uno.md"] = "# Uno\n\nver [[dos|Dos]], [[Área/uno.md]] y [[falta]]\n",
    ["B/dos tres.md"] = "# Dos\n",
    ["dos.md"] = "",
    ["templates/nota.md"] = frontmatter .. "# {{title}}\n\n{{cursor}}\n",
}
local used, offline = {}, false
local replies = {
    ["vault list"] = function()
        return {
            { name = "pc", kind = "local", root = root },
            { name = "casa", kind = "remote", baseUrl = "https://notas.example/" },
        }
    end,
    list = function()
        return vim.iter(notes)
            :map(function(path)
                return { path = path, title = vim.fs.basename(path):gsub("%.md$", ""), wikilinks = {} }
            end)
            :totable()
    end,
    ["folder list"] = function()
        return { { folder = "inbox", subpath = "B" }, { folder = "inbox", subpath = "templates" } }
    end,
    read = function(args)
        return notes[args.path] and { body = notes[args.path] }
    end,
    write = function(args, body)
        notes[args.path] = body
        return { path = args.path }
    end,
    create = function(args)
        local path = args.subpath .. "/" .. args.title .. ".md"
        assert(not notes[path])
        notes[path] = "# " .. args.title .. "\n"
        return { path = path, title = args.title }
    end,
}
vim.fn.executable = function()
    return 1
end
vim.system = function(command, options, on_exit)
    assert(command[1] == "zn" and vim.list_contains(command, "--json") and vim.list_contains(command, "--no-input"))
    local name = replies[command[2]] and command[2] or command[2] .. " " .. command[3]
    local args = {}
    for _, argument in ipairs(command) do
        local key, value = argument:match("^%-%-(%w+)=(.*)$")
        args[key or ""] = value
    end
    for index, argument in ipairs(command) do
        if argument == "--vault" or argument == "--server" then
            used[#used + 1] = name .. " " .. argument .. " " .. command[index + 1]
        end
    end
    local data = not offline and replies[name](args, options.stdin)
    local failure = vim.json.encode({ error = { code = "x", message = "no hay " .. name } })
    local result =
        { code = data and 0 or 1, signal = 0, stdout = data and vim.json.encode(data) or "", stderr = failure }
    if on_exit then
        vim.schedule(function()
            on_exit(result)
        end)
    end
    return {
        wait = function()
            return result
        end,
    }
end
local notices = {}
vim.notify = function(message)
    notices[#notices + 1] = message
end
local function notified(pattern)
    local found = vim.wait(1000, function()
        return (notices[#notices] or ""):find(pattern) ~= nil
    end, 5)
    assert(found, pattern .. ": " .. vim.inspect(notices))
    notices = {}
end

-- Vaults: cada nota sabe de dónde viene.
local cli = require("zennotes.cli")
local pc, casa = unpack(cli.vaults())
assert(casa.prefix == "zennotes://notas.example/" and casa.label == "Servidor: notas.example")
vim.cmd.edit({ args = { root .. "/B/dos tres.md" }, magic = { file = false, bar = false } })
local vault, path = cli.locate(0)
assert(vault == pc and path == "B/dos tres.md")
vim.cmd.edit("/otro/archivo.md")
assert(cli.locate(0) == nil)

-- Servidor: abrir.
require("autocmds")
local uno = "zennotes://notas.example/Área/uno.md"
vim.cmd.edit(uno)
local buffer = vim.api.nvim_get_current_buf()
local function lines()
    return vim.api.nvim_buf_get_lines(buffer, 0, -1, true)
end
assert(lines()[3] == "ver [[dos|Dos]], [[Área/uno.md]] y [[falta]]" and #lines() == 3)
assert(vim.bo.filetype == "markdown" and vim.bo.buftype == "acwrite" and not vim.bo.modified)
vim.cmd("silent! undo")
assert(#lines() == 3, "deshacer no vacía la nota")
assert(used[#used] == "read --server https://notas.example/" or used[#used]:find("^list "))

-- Servidor: guardar, sin pisar un cambio ajeno.
vim.api.nvim_buf_set_lines(buffer, 3, 3, true, { "mío" })
vim.cmd.write()
assert(notes["Área/uno.md"]:find("\nmío\n$") and not vim.bo.modified)
notes["Área/uno.md"] = "ajeno\n"
vim.api.nvim_buf_set_lines(buffer, 4, 4, true, { "otro" })
vim.cmd.write()
assert(notes["Área/uno.md"] == "ajeno\n" and vim.bo.modified)
notified("cambió en el servidor")
vim.cmd("write!")
assert(notes["Área/uno.md"]:find("\notro\n$") and not vim.bo.modified)
offline = true
vim.api.nvim_buf_set_lines(buffer, 5, 5, true, { "sin red" })
vim.cmd.write()
assert(vim.bo.modified)
notified("no hay read")
offline = false
vim.cmd.write()
assert(not vim.bo.modified, "sin conflicto al volver la conexión")

-- Una nota que no se cargó no se guarda vacía encima de la del servidor.
vim.cmd.edit("zennotes://notas.example/nueva.md")
notified("no hay read")
vim.api.nvim_buf_set_lines(0, 0, -1, true, { "texto" })
vim.cmd.write()
assert(not notes["nueva.md"] and vim.bo.modified)
notified("no llegó a cargarse")
vim.cmd("bwipeout!")
vim.api.nvim_set_current_buf(buffer)

-- Servidor: enlaces.
local client
assert(vim.wait(1000, function()
    client = vim.lsp.get_clients({ bufnr = buffer, name = "zennotes" })[1]
    return client ~= nil and client.initialized
end, 5))
vim.wait(50)
local function request(method, line, column)
    vim.api.nvim_buf_set_lines(buffer, 0, 1, true, { line })
    local params = { textDocument = { uri = uno }, position = { line = 0, character = column } }
    return client:request_sync("textDocument/" .. method, params, 1000, buffer).result
end
local function destination(line, column)
    local found = request("definition", line, column)
    return type(found) == "table" and found.uri or nil
end
assert(destination("ñ [[dos|Dos]] [[B/dos tres.md#a]]", 3) == "zennotes://notas.example/dos.md")
assert(destination("ñ [[dos|Dos]] [[B/dos tres.md#a]]", 20) == "zennotes://notas.example/B/dos tres.md")
assert(destination("| [[DOS\\|Dos]] |", 5) == "zennotes://notas.example/dos.md", "enlace dentro de una tabla")
assert(destination("ñ [[dos|Dos]] y", 1) == nil and destination("[[falta]]", 4) == nil)
local completed = request("completion", "ñ [[dos tr]] y", 11).items
assert(#completed == 1 and completed[1].textEdit.newText == "dos tres]]")
assert(vim.deep_equal(completed[1].textEdit.range, {
    start = { line = 0, character = 5 },
    ["end"] = { line = 0, character = 13 },
}))
assert(#request("completion", "[[", 2).items == vim.tbl_count(notes))
assert(vim.tbl_isempty(request("completion", "[[dos]] y", 9)))
vim.cmd.write()

-- Nota nueva: plantilla, título, carpeta, y el frontmatter en la primera línea.
local zennotes = require("zennotes")
vim.g.ZENNOTES_VAULT = "casa"
local title
vim.ui.input = function(_, callback)
    callback(title)
end
local offered
vim.ui.select = function(items, options, callback)
    offered = vim.tbl_map(options.format_item, items)
    callback(items[1])
end
title = "Dos"
zennotes.new()
notified("Ya existe «dos», en dos%.md")
vim.wait(50)
assert(not notes["B/Dos.md"])
title = "Idea nueva"
zennotes.new()
assert(vim.wait(1000, function()
    return vim.api.nvim_buf_get_name(0) == "zennotes://notas.example/B/Idea nueva.md"
end, 5))
local today = os.date("%Y-%m-%d")
assert(notes["B/Idea nueva.md"] == ("---\ntipo: permanente\ncreated: %s\n---\n\n# Idea nueva\n\n\n"):format(today))
assert(vim.deep_equal(vim.api.nvim_win_get_cursor(0), { 8, 0 }))
assert(vim.deep_equal(offered, { "B", "quick", "Raíz del vault" }), "sin la carpeta de plantillas")

-- Diaria: sin plantilla propia, una nota vacía con la fecha; si ya existe, solo se abre.
for _ = 1, 2 do
    zennotes.daily(0)
    assert(vim.wait(1000, function()
        return vim.api.nvim_buf_get_name(0) == ("zennotes://notas.example/daily/%s.md"):format(today)
    end, 5))
    vim.api.nvim_set_current_buf(buffer)
end
assert(notes["daily/" .. today .. ".md"] == "# " .. today .. "\n\n")

-- Enlazar la selección a una nota nueva, con letras de varios bytes en los bordes.
title = "Ñandú"
vim.api.nvim_buf_set_lines(buffer, 0, -1, true, { "el ñandú ágil", "fin" })
vim.cmd("normal! gg0wviw")
zennotes.link_new()
assert(vim.wait(1000, function()
    return lines()[1] == "el [[Ñandú|ñandú]] ágil"
end, 5))
vim.api.nvim_set_current_buf(buffer)

-- Casillas.
local function toggled(line)
    vim.api.nvim_set_current_line(line)
    zennotes.toggle_checkbox()
    return vim.api.nvim_get_current_line()
end
local states = { "- [ ] a", "- [/] a", "- [x] a", "- [-] a", "- [>] a", "- [ ] a" }
for index = 1, #states - 1 do
    assert(toggled(states[index]) == states[index + 1])
end
assert(toggled("  * [X] a") == "  * [-] a" and toggled("2. [ ] a") == "2. [/] a")
assert(toggled("  texto") == "  - [ ] texto" and toggled("1) a") == "1) [ ] a")

-- Nada se hizo en el otro vault.
for _, call in ipairs(used) do
    assert(call:find("--server https://notas.example/", 1, true), call)
end
print("zennotes checks passed")
