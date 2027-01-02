---Notas del servidor en búferes `zennotes://servidor/ruta.md`, que `zn` lee y guarda.
---markdown-oxide solo trabaja con archivos: aquí, un servidor LSP dentro de Neovim completa `[[` y sigue los enlaces.
local cli = require("zennotes.cli")

local M = {}

---@return string? target Nota del enlace `[[…]]` que hay en la columna, en bytes desde 0
local function link_at(line, column)
    local from = 1
    while true do
        local first, last, target = line:find("%[%[([^%]|#^]+)[^%]]*%]%]", from)
        if not first then
            return nil
        elseif column >= first - 1 and column < last then
            return vim.trim((target:gsub("\\$", "")))
        end
        from = last + 1
    end
end

---Nota a la que apunta un enlace, que puede llevar la carpeta o la extensión.
function M.resolve(notes, target)
    local title = vim.fn.tolower((vim.fs.basename(target):gsub("%.md$", "")))
    return vim.iter(notes):find(function(note)
        return vim.fn.tolower(note.title) == title
    end)
end

local function complete(notes, line, row, column)
    local start, typed = line:sub(1, column):match(".*%[%[()([^%]|#]*)$")
    if not start then
        return {}
    elseif typed:find("%S") then
        -- blink.cmp solo compara la última palabra, y los títulos tienen varias.
        notes = vim.fn.matchfuzzy(notes, typed, { key = "title" })
    end
    -- mini.pairs ya ha escrito el cierre: se reemplaza para no duplicarlo.
    local stop = line:sub(column + 1, column + 2) == "]]" and column + 2 or column
    local items = vim.tbl_map(function(note)
        return {
            label = note.title,
            labelDetails = { description = vim.fs.dirname(note.path) },
            kind = vim.lsp.protocol.CompletionItemKind.File,
            textEdit = {
                newText = note.title .. "]]",
                range = { start = { line = row, character = start - 1 }, ["end"] = { line = row, character = stop } },
            },
        }
    end, notes)
    return { isIncomplete = true, items = items }
end

---@param vault zennotes.Vault
local function server(vault)
    return function(dispatchers)
        local notes, last_id, closing = {}, 0, false
        local function at(params)
            local row = params.position.line
            local buffer = vim.uri_to_bufnr(params.textDocument.uri)
            return vim.api.nvim_buf_get_lines(buffer, row, row + 1, true)[1], row, params.position.character
        end
        local methods = {
            initialize = function()
                return {
                    capabilities = {
                        positionEncoding = "utf-8",
                        textDocumentSync = { openClose = true },
                        completionProvider = { triggerCharacters = { "[" } },
                        definitionProvider = true,
                    },
                }
            end,
            ["textDocument/completion"] = function(params)
                return complete(notes, at(params))
            end,
            ["textDocument/definition"] = function(params)
                local line, _, column = at(params)
                local target = link_at(line, column)
                local note = target and M.resolve(notes, target)
                local origin = { line = 0, character = 0 }
                return note and { uri = vault.prefix .. note.path, range = { start = origin, ["end"] = origin } }
            end,
        }
        return {
            request = function(method, params, callback, replied)
                last_id = last_id + 1
                callback(nil, methods[method] and methods[method](params) or vim.NIL)
                if replied then
                    replied(last_id)
                end
                return true, last_id
            end,
            notify = function(method)
                if method == "textDocument/didOpen" then
                    cli.start(vault, { "list", cli.ALL }, nil, function(found)
                        notes = found or notes
                    end)
                elseif method == "exit" then
                    closing = true
                    dispatchers.on_exit(0, 0)
                end
                return true
            end,
            is_closing = function()
                return closing
            end,
            terminate = function()
                closing = true
            end,
        }
    end
end

---Para `BufReadCmd`.
function M.read(buffer)
    local vault, path = cli.locate(buffer)
    local note = vault and cli.wait(vault, { "read", "--path=" .. path })
    vim.bo[buffer].buftype = "acwrite"
    vim.b[buffer].zennotes_saved = note and vim.fn.sha256(note.body) or nil
    if not note then
        return
    end
    -- Sin historial, para que deshacer no deje la nota vacía.
    local levels = vim.bo[buffer].undolevels
    vim.bo[buffer].undolevels = -1
    vim.api.nvim_buf_set_lines(buffer, 0, -1, true, vim.split((note.body:gsub("\n$", "")), "\n"))
    vim.bo[buffer].undolevels = levels
    vim.bo[buffer].modified = false
    vim.bo[buffer].filetype = "markdown"
    vim.lsp.start({ name = "zennotes", cmd = server(vault), root_dir = vault.prefix }, { bufnr = buffer })
end

---Para `BufWriteCmd`. No reemplaza una nota que cambió en el servidor después de abrirla, salvo con `:write!`.
function M.write(buffer)
    local vault, path = cli.locate(buffer)
    local saved = vim.b[buffer].zennotes_saved
    if not vault or not saved then
        cli.warn("No se guardó: la nota no llegó a cargarse.\nLas nuevas se crean con <leader>on.")
        return
    end
    -- shortcut: otro cambio entre esta lectura y la escritura se pierde; evitarlo cuando `zn write` admita condiciones.
    local current = cli.wait(vault, { "read", "--path=" .. path })
    if not current then
        return
    elseif vim.fn.sha256(current.body) ~= saved and vim.v.cmdbang == 0 then
        cli.warn(
            "No se guardó: la nota cambió en el servidor.\n:edit! la recarga sin tus cambios.\n:write! la reemplaza."
        )
        return
    end
    local body = table.concat(vim.api.nvim_buf_get_lines(buffer, 0, -1, true), "\n") .. "\n"
    if cli.wait(vault, { "write", "--path=" .. path, "--body=-" }, body) then
        vim.b[buffer].zennotes_saved = vim.fn.sha256(body)
        vim.bo[buffer].modified = false
    end
end

return M
