local pixel = require("ui.pixel")
local themes = require("themes")
local width, pane_gap = 60, 4
local photo = { path = vim.fs.joinpath(vim.fn.stdpath("config"), "assets", "toby.png"), height = 25, ready = false }

vim.api.nvim_create_autocmd("User", {
    pattern = "SnacksDashboardOpened",
    once = true,
    callback = function()
        if not Snacks.config.image.enabled or not vim.uv.fs_stat(photo.path) then
            return
        end
        Snacks.image.terminal.detect(function()
            photo.ready = Snacks.image.supports_terminal()
            Snacks.dashboard.update()
        end)
    end,
})

vim.api.nvim_create_autocmd("ColorScheme", {
    callback = function()
        Snacks.dashboard.update()
    end,
})

local function draw_photo(dashboard, position)
    local buffer = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_open_win(buffer, false, {
        relative = "win",
        win = dashboard.win,
        bufpos = { position[1] - 1, position[2] + 1 },
        row = 0,
        col = 0,
        width = width,
        height = photo.height,
        style = "minimal",
        border = "none",
        focusable = false,
        noautocmd = true,
        zindex = Snacks.config.styles.dashboard.zindex + 1,
    })
    -- Con inline no se escribe un error si falta ImageMagick: un PNG no lo necesita.
    Snacks.image.placement.new(buffer, photo.path, { inline = true, conceal = true, auto_resize = true })

    local function close()
        vim.schedule(function()
            pcall(vim.api.nvim_buf_delete, buffer, { force = true })
        end)
        return true
    end
    dashboard.on("UpdatePre", close, dashboard.augroup)
    dashboard.on("Closed", close, dashboard.augroup)
end

---Toby y el Jefe Maestro, uno al lado del otro.
local function portrait()
    local toby, halo = themes.toby.art, themes.halo.art
    local chief = pixel.lines(halo.sprite, halo.colors)
    local text = {}
    for row, line in ipairs(pixel.lines(toby.sprite, toby.colors)) do
        vim.list_extend(text, line)
        text[#text + 1] = { "    " }
        vim.list_extend(text, chief[row])
        text[#text + 1] = { "\n" }
    end
    text[#text] = nil
    return { text = text, align = "center", padding = 1 }
end

local function title()
    local text = table.concat(themes.current().title, "\n")
    return { header = text .. "\n\n\u{f0e7} Powered By \u{e62f} eovim", padding = 1 }
end

local function sections(dashboard)
    local version, size = vim.version(), dashboard:size()
    local beside = size.width >= 2 * width + pane_gap
    local left = title()
    if beside and photo.ready then
        left = { text = ("\n"):rep(photo.height - 1), render = draw_photo }
    elseif beside then
        left = { portrait(), title() }
    elseif size.height >= 36 then
        left = portrait()
    end
    return {
        left,
        {
            pane = beside and 2 or 1,
            { section = "keys", gap = 1, padding = 1 },
            { icon = "\u{f0c5} ", title = "Archivos recientes", section = "recent_files", indent = 2, padding = 1 },
            {
                align = "center",
                footer = ("Neovim %d.%d.%d · %d plugins"):format(
                    version.major,
                    version.minor,
                    version.patch,
                    vim.tbl_count(require("pack").plugins)
                ),
            },
        },
    }
end

return {
    width = width,
    pane_gap = pane_gap,
    preset = {
        keys = {
            { icon = "\u{f002} ", key = "f", desc = "Buscar archivo", action = ":lua Snacks.picker.files()" },
            { icon = "\u{f15b} ", key = "n", desc = "Archivo nuevo", action = ":enew | startinsert" },
            { icon = "\u{f022} ", key = "g", desc = "Buscar texto", action = ":lua Snacks.picker.grep()" },
            { icon = "\u{f0c5} ", key = "r", desc = "Archivos recientes", action = ":lua Snacks.picker.recent()" },
            {
                icon = "\u{f1da} ",
                key = "s",
                desc = "Recuperar la sesión",
                action = ":lua require('utils.session').restore()",
                enabled = function()
                    return require("utils.session").exists()
                end,
            },
            {
                icon = "\u{f423} ",
                key = "c",
                desc = "Configuración",
                action = ":lua Snacks.picker.files({ cwd = vim.fn.stdpath('config') })",
            },
            { icon = "\u{f1fc} ", key = "t", desc = "Cambiar tema", action = ":lua Snacks.picker.colorschemes()" },
            { icon = "\u{f426} ", key = "q", desc = "Salir", action = ":qa" },
        },
    },
    sections = { sections },
}
