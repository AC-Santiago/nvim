---Envía el archivo o la selección a una IA abierta en herdr o en herdr-core (`hc`).
local M = {}

-- `hc send` siempre pulsa Enter: en una consola, el mensaje se ejecutaría como un comando.
local shells = { "bash", "cmd", "fish", "nu", "powershell", "pwsh", "sh", "zsh" }

local function list(command)
    if vim.fn.executable(command[1]) == 0 then
        return {}
    end
    local result = vim.system(command, { text = true }):wait(3000)
    return result.code == 0 and vim.json.decode(result.stdout, { luanil = { object = true } }) or {}
end

local function targets()
    local found = {}
    for _, pane in ipairs(vim.tbl_get(list({ "herdr", "pane", "list" }), "result", "panes") or {}) do
        if pane.pane_id ~= vim.env.HERDR_PANE_ID then
            found[#found + 1] = {
                name = pane.agent or pane.label or pane.terminal_title_stripped or "panel " .. pane.pane_id,
                cwd = pane.cwd,
                -- Si herdr no reconoce la IA, podría ser una consola: solo escribe, sin pulsar Enter.
                draft = not pane.agent,
                send = pane.agent and { "herdr", "agent", "prompt", pane.pane_id }
                    or { "herdr", "pane", "send-text", pane.pane_id },
            }
        end
    end
    for _, terminal in ipairs(list({ "hc", "ls", "--json" }).terminals or {}) do
        local program = (terminal.agent or ""):lower():gsub("%.exe$", "")
        if terminal.address ~= vim.env.HC_TERMINAL_ID and program ~= "" and not vim.list_contains(shells, program) then
            found[#found + 1] = {
                name = terminal.name or program,
                cwd = terminal.cwd,
                send = { "hc", "send", terminal.address },
            }
        end
    end
    return found
end

local function location()
    local file = vim.api.nvim_buf_get_name(0)
    if vim.bo.buftype ~= "" or vim.fn.filereadable(file) == 0 then
        return nil, "Este búfer no es un archivo guardado."
    elseif vim.bo.modified then
        return nil, "Guarda el archivo antes: la IA lo lee del disco."
    elseif not vim.fn.mode():find("^[vV\22]") then
        return file
    end
    local first, last = vim.fn.line("v"), vim.fn.line(".")
    return ("%s:%d-%d"):format(file, math.min(first, last), math.max(first, last))
end

local function send(target, text)
    vim.system(vim.list_extend(target.send, { text }), { text = true }, function(result)
        vim.schedule(function()
            if result.code ~= 0 then
                vim.notify(vim.trim(result.stderr .. result.stdout), vim.log.levels.ERROR, { title = target.name })
            elseif target.draft then
                vim.notify("Mensaje escrito. Pulsa Enter en el panel para enviarlo.", nil, { title = target.name })
            end
        end)
    end)
end

function M.send()
    local place, problem = location()
    local found = place and targets() or {}
    if #found == 0 then
        vim.notify(problem or "No hay ninguna IA abierta en herdr.", vim.log.levels.WARN)
        return
    end
    local function ask(target)
        if not target then
            return
        end
        vim.ui.input({ prompt = ("Mensaje para %s: "):format(target.name) }, function(message)
            message = vim.trim(message or "")
            if message ~= "" then
                -- Al principio, un «-» parecería una opción de herdr y un «/», un comando de la IA.
                send(target, ("En %s: %s"):format(place, message))
            end
        end)
    end
    if #found == 1 then
        return ask(found[1])
    end
    vim.ui.select(found, {
        prompt = "Enviar a",
        format_item = function(target)
            return ("%s · %s"):format(target.name, vim.fn.fnamemodify(target.cwd or "", ":~"))
        end,
    }, ask)
end

return M
