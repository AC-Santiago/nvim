---`zn`, el programa de terminal de ZenNotes. Responde igual para un vault local y para un servidor,
---y guarda él las claves.
local M = {
    -- Sin límite, `zn` solo devuelve 50 notas.
    ALL = "--limit=100000",
}

---@class zennotes.Vault
---@field name string
---@field place "local"|"servidor"
---@field label string
---@field prefix string Principio del nombre de sus búferes; detrás va la ruta de la nota
---@field target string[] Opción de `zn` que lo elige

local vaults ---@type zennotes.Vault[]?

function M.warn(message)
    vim.notify(message, vim.log.levels.WARN, { title = "ZenNotes" })
end

local function command(vault, args)
    return vim.iter({ "zn", args, vault and vault.target or {}, "--json", "--no-input" }):flatten():totable()
end

---@param result vim.SystemCompleted
---@return any? data `nil` si falló, con el aviso ya dado
local function decode(result)
    if result.signal ~= 0 and result.code ~= 124 then
        return nil -- Lo canceló Neovim: la búsqueda o la vista previa ya no hacen falta.
    end
    local failed = result.code ~= 0
    local ok, data = pcall(vim.json.decode, failed and result.stderr or result.stdout, { luanil = { object = true } })
    if ok and not failed then
        return data
    end
    local message = ok and vim.tbl_get(data, "error", "message") or vim.trim(result.stderr)
    M.warn(message ~= "" and message or "`zn` no respondió.")
end

---Espera la respuesta. Para abrir y guardar, que en Neovim son operaciones síncronas.
---@param vault? zennotes.Vault
---@param args string[]
---@param stdin? string
function M.wait(vault, args, stdin)
    return decode(vim.system(command(vault, args), { text = true, stdin = stdin }):wait(15000))
end

---No espera: llama a `callback` con la respuesta, o con `nil` si falló.
---@param vault zennotes.Vault
---@param args string[]
---@param stdin? string
---@param callback fun(data: any?)
function M.start(vault, args, stdin, callback)
    return vim.system(
        command(vault, args),
        { text = true, stdin = stdin },
        vim.schedule_wrap(function(result)
            callback(decode(result))
        end)
    )
end

local function describe(vault)
    if vault.kind == "local" then
        local root = vim.fs.normalize(vault.root)
        return {
            name = vault.name,
            place = "local",
            label = "Local: " .. vim.fn.fnamemodify(root, ":~"),
            prefix = root .. "/",
            target = { "--vault", root },
        }
    end
    local host = vault.baseUrl:gsub("^%w+://", ""):gsub("/+$", "")
    return {
        name = vault.name,
        place = "servidor",
        label = "Servidor: " .. host,
        prefix = "zennotes://" .. host .. "/",
        target = { "--server", vault.baseUrl },
    }
end

---Vaults y servidores que conoce `zn`.
---@return zennotes.Vault[]
function M.vaults()
    if vaults then
        return vaults
    elseif vim.fn.executable("zn") == 0 then
        M.warn("Falta el programa `zn`.\nSe instala en la app de ZenNotes: Settings → CLI.")
        return {}
    end
    local found = M.wait(nil, { "vault", "list" })
    if found and #found == 0 then
        M.warn("`zn` no conoce ningún vault.\nAñádelo con `zn vault add` o `zn connect`.")
    elseif found then
        vaults = vim.tbl_map(describe, found)
    end
    return vaults or {}
end

---Olvida la lista, para ver los vaults añadidos con Neovim abierto.
function M.refresh()
    vaults = nil
end

---@return zennotes.Vault? vault, string? path `nil` si el búfer no es una nota
function M.locate(buffer)
    local name = vim.api.nvim_buf_get_name(buffer)
    if not name:find("^%w+://") then
        name = vim.fs.normalize(name)
    end
    for _, vault in ipairs(M.vaults()) do
        if vim.startswith(name, vault.prefix) then
            return vault, name:sub(#vault.prefix + 1)
        end
    end
end

return M
