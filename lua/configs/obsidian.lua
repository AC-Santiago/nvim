local DATE = "%Y-%m-%d-%a"
local DATETIME = DATE .. " %H:%M"
local DAY = 86400

local M = { vault = vim.fs.normalize(vim.env.OBSIDIAN_VAULT_PATH or "~/Escritorio/Notas/ZenVault") }

local function key(suffix, command, desc, mode)
    return { "<leader>o" .. suffix, ("<Cmd>Obsidian %s<CR>"):format(command), desc = "Obsidian: " .. desc, mode = mode }
end

M.keys = {
    key("n", "new", "Nueva nota"),
    key("o", "open", "Abrir en la aplicación"),
    key("s", "search", "Buscar notas"),
    key("q", "quick_switch", "Cambiar nota"),
    key("t", "today", "Nota de hoy"),
    key("y", "yesterday", "Nota de ayer"),
    key("m", "tomorrow", "Nota de mañana"),
    key("b", "backlinks", "Notas que enlazan a esta"),
    key("l", "links", "Enlaces de la nota"),
    key("g", "tags", "Buscar por etiqueta"),
    key("c", "toggle_checkbox", "Alternar casilla"),
    key("p", "paste_img", "Pegar imagen"),
    key("T", "template", "Insertar plantilla"),
    key("r", "rename", "Renombrar nota"),
    key("e", "extract_note", "Extraer a nueva nota", "v"),
    key("k", "link", "Enlazar a una nota", "v"),
    key("K", "link_new", "Enlazar a una nota nueva", "v"),
}

local function date(format, offset)
    return function()
        return os.date(format, os.time() + (offset or 0))
    end
end

---Esquema de vault-cli: YYYYMMDDHHMMSS-slug, con acentos.
local function note_id(title)
    local slug = vim.fn.tolower(title or ""):gsub("%s+", "-")
    slug = vim.fn.substitute(slug, "[^a-z0-9áéíóúñü-]", "", "g"):gsub("%-+", "-"):gsub("^%-", ""):gsub("%-$", "")
    return os.date("%Y%m%d%H%M%S") .. (slug ~= "" and "-" .. slug or "")
end

local function frontmatter(note)
    local now = os.date(DATETIME)
    local out = vim.tbl_extend("keep", { actualizado = now }, note.metadata, {
        tipo = "permanente",
        fuente = "",
        estado = "activo",
        creado = now,
        relacionadas = {},
    })
    out.id = nil
    if vim.tbl_isempty(out.aliases) then
        out.aliases = nil
    end
    return out
end

function M.setup()
    require("obsidian").setup({
        legacy_commands = false,
        workspaces = { { name = "SantiagoAC", path = M.vault } },
        notes_subdir = "vault/rough",
        new_notes_location = "notes_subdir",
        note = { template = "nota-fugaz-fleeting.md" },
        note_id_func = note_id,
        frontmatter = {
            func = frontmatter,
            sort = { "tipo", "fuente", "estado", "creado", "actualizado", "tags", "relacionadas" },
        },
        templates = {
            folder = "vault/templates",
            date_format = DATE,
            substitutions = {
                yesterday = date(DATE, -DAY),
                tomorrow = date(DATE, DAY),
                week = date("%Y-W%V"),
                datetime = date(DATETIME),
            },
        },
        daily_notes = {
            folder = "vault/daily",
            date_format = DATE,
            alias_format = "%A, %d de %B de %Y",
            default_tags = { "daily", "journal" },
            template = "daily.md",
            workdays_only = false,
        },
        attachments = {
            folder = "vault/attachments",
            img_name_func = date("img-%Y%m%d%H%M%S"),
        },
        picker = { name = "snacks.picker" },
        footer = {
            format = "󰿨 {{backlinks}} backlinks │ 󰠱 {{properties}} props │ 󰈙 {{words}} words",
            separator = string.rep("─", 80),
        },
        callbacks = {
            enter_note = function()
                vim.opt_local.spelllang = { "es", "en" }
            end,
        },
        checkbox = { order = { " ", "/", "x", "~", "!", ">" } },
    })
    -- El FileType que cargó el plugin ya pasó: sin repetirlo, la primera nota queda sin enlazar.
    vim.api.nvim_exec_autocmds("FileType", { group = "obsidian_setup", buffer = 0, modeline = false })
end

return M
