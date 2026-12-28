local M = { plugins = {} }
local api = vim.api

---@class pack.Spec
---@field [1] string Repositorio de GitHub ("autor/nombre")
---@field version? string|vim.VersionRange
---@field cond? boolean `false` descarta el plugin
---@field deps? string[] Nombres que se cargan antes
---@field event? string|string[] "Evento" o "Evento patrón"; "Later" espera al primer dibujado
---@field cmd? string|string[]
---@field keys? table[] { lhs, rhs, desc =, mode = }; un rhs de texto necesita su comando en `cmd`
---@field lazy? boolean `true` lo deja solo para `deps` o `load()`
---@field config? fun()
---@field build? fun(path: string) Se ejecuta tras instalar o actualizar

local function list(value)
    return type(value) == "table" and value or { value }
end

---Sin efecto si ya está cargado o si `cond` lo descartó.
function M.load(name)
    local plugin = M.plugins[name]
    if not plugin or plugin.loaded then
        return
    end
    plugin.loaded = true
    for _, command in ipairs(list(plugin.cmd)) do
        pcall(api.nvim_del_user_command, command)
    end
    for _, dependency in ipairs(plugin.deps or {}) do
        M.load(dependency)
    end
    vim.cmd.packadd({ name, bang = vim.v.vim_did_init == 0 })
    if plugin.config then
        plugin.config()
    end
end

local function on_event(name, event)
    local kind, pattern = event:match("^(%S+)%s*(.*)$")
    local later = kind == "Later"
    api.nvim_create_autocmd(later and "UIEnter" or kind, {
        pattern = pattern ~= "" and pattern or nil,
        once = true,
        callback = function()
            if later then
                vim.schedule(function()
                    M.load(name)
                end)
            else
                M.load(name)
            end
        end,
    })
end

local function on_command(name, command)
    api.nvim_create_user_command(command, function(call)
        M.load(name)
        local range = call.range == 2 and { call.line1, call.line2 } or call.range == 1 and { call.line1 } or nil
        vim.cmd({ cmd = command, args = call.fargs, bang = call.bang, mods = call.smods, range = range })
    end, {
        bang = true,
        nargs = "*",
        range = true,
        complete = function(_, line)
            M.load(name)
            return vim.fn.getcompletion(line, "cmdline")
        end,
    })
end

local function on_key(name, key)
    local lhs, rhs = key[1], key[2]
    local opts = { desc = key.desc, expr = key.expr, silent = true }
    vim.keymap.set(key.mode or "n", lhs, type(rhs) == "string" and rhs or function()
        M.load(name)
        return rhs()
    end, opts)
end

---@param specs pack.Spec[]
function M.add(specs)
    local sources, eager = {}, {}
    for _, spec in ipairs(specs) do
        if spec.cond ~= false then
            local name = spec[1]:match("[^/]+$")
            M.plugins[name] = spec
            sources[#sources + 1] = { src = "https://github.com/" .. spec[1], version = spec.version }
            if not (spec.event or spec.cmd or spec.keys or spec.lazy) then
                eager[#eager + 1] = name
            end
        end
    end

    api.nvim_create_autocmd("PackChanged", {
        callback = function(event)
            local plugin = M.plugins[event.data.spec.name]
            if plugin and plugin.build and event.data.kind ~= "delete" then
                plugin.build(event.data.path)
            end
        end,
    })
    vim.pack.add(sources, { confirm = false, load = function() end })

    for name, spec in pairs(M.plugins) do
        for _, event in ipairs(list(spec.event)) do
            on_event(name, event)
        end
        for _, command in ipairs(list(spec.cmd)) do
            on_command(name, command)
        end
        for _, key in ipairs(spec.keys or {}) do
            on_key(name, key)
        end
    end
    vim.iter(eager):each(M.load)
end

function M.setup()
    local specs = require("configs.languages").plugins()
    local directory = vim.fs.joinpath(vim.fn.stdpath("config"), "lua", "plugins")
    local files = vim.iter(vim.fs.dir(directory))
        :map(function(file)
            return file:match("^(.+)%.lua$")
        end)
        :totable()
    table.sort(files)
    for _, file in ipairs(files) do
        vim.list_extend(specs, require("plugins." .. file))
    end
    M.add(specs)
end

return M
