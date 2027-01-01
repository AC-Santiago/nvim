-- Ejecutar desde stdpath("config"), con los plugins instalados.
vim.opt.rtp:prepend(vim.fn.getcwd())

local MODES = { n = "n", x = "x", v = "x", i = "i", c = "c", t = "t", ["!"] = "ic", [""] = "nx" }

local function normalize(lhs)
    return vim.fn.keytrans(vim.keycode((lhs:gsub("<localleader>", "\\"):gsub("<leader>", " "))))
end

---@return string[] Un identificador "modo tecla" por cada modo
local function identifiers(modes, lhs)
    local result = {}
    for _, mode in ipairs(type(modes) == "table" and modes or { modes }) do
        for short in (MODES[mode] or ""):gmatch(".") do
            result[#result + 1] = short .. " " .. normalize(lhs)
        end
    end
    return result
end

local defined, seen, repeated = {}, {}, {}
local set = vim.keymap.set
vim.keymap.set = function(modes, lhs, rhs, opts)
    local buffer = opts and (opts.buf or opts.buffer) and "búfer " or ""
    for _, id in ipairs(identifiers(modes, lhs)) do
        if seen[buffer .. id] then
            repeated[#repeated + 1] = buffer .. id
        end
        seen[buffer .. id], defined[id] = true, true
    end
    return set(modes, lhs, rhs, opts)
end

-- init.lua avisa de los fallos en vez de detenerse.
local notify = vim.notify
vim.notify = function(message, level)
    assert((level or 0) < vim.log.levels.WARN, message)
end
dofile("init.lua")
vim.notify = notify
vim.api.nvim_exec_autocmds("LspAttach", { buffer = 0, data = { client_id = 0 } })
require("configs.languages").rust = true
vim.cmd.source("after/ftplugin/rust.lua")
vim.keymap.set = set
assert(#repeated == 0, "Atajos definidos dos veces: " .. vim.inspect(repeated))

-- Los plugins descartados aquí (SQL, Obsidian sin bóveda, Windows) también declaran atajos.
local specs = {}
for _, profile in pairs(require("configs.languages").configs) do
    vim.list_extend(specs, profile.plugins or {})
end
for file in vim.fs.dir("lua/plugins") do
    vim.list_extend(specs, require("plugins." .. file:gsub("%.lua$", "")))
end
for _, spec in ipairs(specs) do
    for _, key in ipairs(spec.keys or {}) do
        for _, id in ipairs(identifiers(key.mode or "n", key[1])) do
            defined[id] = true
        end
    end
end

local originals = {
    n = [[<C-h> <C-j> <C-k> <C-l> <Esc> <C-s> <C-c> ; - <Tab> <S-Tab> <C-n> <C-S-v> <C-=> <C--> <C-y> <C-.> <C-Enter>
        <leader>n <leader>rn <leader>ch <leader>fm <leader>/ <leader>b <leader>x <leader>e <localleader>e
        <leader>ff <leader>fa <leader>fw <leader>fb <leader>fh <leader>fo <leader>fz <leader>fp <leader>fc
        <leader>ma <leader>cm <leader>gt <leader>pt <leader>th <leader>ga <leader>gl <leader>lg <leader>wK <leader>wk
        <leader>snl <leader>snh <leader>sna <leader>snd <leader>snt <localleader>p <leader>du
        <leader>h <leader>v <A-h> <A-v> <A-i>
        gd gD gr gi <leader>D <leader>ra <leader>ca <leader>sh <leader>ds <leader>ih <leader>wa <leader>wr <leader>wl
        <leader>aa <leader>as <leader>ad <leader>at <leader>af <leader>ap <leader>ag <leader>ao
        <localleader>d <localleader>dB <localleader>db <localleader>dc <localleader>da <localleader>dC <localleader>dg
        <localleader>di <localleader>dj <localleader>dk <localleader>dl <localleader>do <localleader>dO <localleader>dp
        <localleader>dr <localleader>ds <localleader>dt <localleader>dw
        <leader>on <leader>oo <leader>os <leader>oq <leader>ot <leader>oy <leader>om <leader>ob <leader>ol <leader>og
        <leader>oc <leader>op <leader>oT <leader>or
        K <leader>tt <localleader>rh <localleader>roc <localleader>rpm <localleader>rca <localleader>rr
        <localleader>rem <localleader>rj <localleader>rd <localleader>ree <localleader>rc]],
    x = [[<leader>/ <leader>ca <C-S-v> <C-.> <C-Enter> <leader>at <leader>av <leader>ap <localleader>d
        <leader>oe <leader>ok <leader>oK]],
    i = "<C-b> <C-e> <C-h> <C-j> <C-k> <C-l> jk <C-S-v> <C-y> <C-.>",
    c = "<C-S-v>",
    t = "<C-x> <A-h> <A-v> <A-i> <C-S-v> <C-.>",
}

local removed = {
    -- zR y zM son los nativos, uv.nvim define su menú y el resto era de noice y CopilotChat.
    n = [[zR zM <localleader>xu <C-f> <C-b>
        <leader>cc <leader>ce <leader>ct <leader>cr <leader>cf <leader>cd <leader>cb <leader>cs]],
    x = "zR zM <leader>ce <leader>ct <leader>cr <leader>cf <leader>cd <leader>cb <leader>cs",
    i = "<C-f>",
    c = "<S-Enter>",
}

local function each(groups, callback)
    for mode, keys in pairs(groups) do
        for lhs in keys:gmatch("%S+") do
            callback(mode .. " " .. normalize(lhs))
        end
    end
end

local kept = {}
each(originals, function(id)
    assert(defined[id], "Falta el atajo original " .. id)
    kept[id] = true
end)
each(removed, function(id)
    assert(not defined[id], "Sigue definido un atajo retirado: " .. id)
end)

for id in pairs(defined) do
    for original in pairs(kept) do
        local slows = not kept[id] and #id > #original and vim.startswith(id, original)
        assert(not slows, ("%s obliga a esperar al atajo original %s"):format(id, original))
    end
end

local names = { Normal = "n", Visual = "x", ["Inserción"] = "i", Comandos = "c", Terminal = "t" }
local documented = {}
for line in io.lines("KEYBINDINGS.md") do
    local keys, modes = line:match("^| (`.+`) | ([^|`]+) | [^|]+ |$")
    for lhs in (keys or ""):gmatch("`([^`]+)`") do
        for name in modes:gmatch("[^, ]+") do
            local id = assert(names[name], line) .. " " .. normalize(lhs)
            assert(not documented[id], "Documentado dos veces: " .. id)
            documented[id] = true
        end
    end
end

local function difference(left, right)
    local result = vim.tbl_filter(function(id)
        return not right[id]
    end, vim.tbl_keys(left))
    table.sort(result)
    return result
end
local missing, unreal = difference(defined, documented), difference(documented, defined)
assert(#missing == 0, "Faltan en KEYBINDINGS.md: " .. vim.inspect(missing))
assert(#unreal == 0, "KEYBINDINGS.md describe atajos inexistentes: " .. vim.inspect(unreal))

print(("%d atajos definidos, documentados y sin repetir"):format(vim.tbl_count(defined)))
