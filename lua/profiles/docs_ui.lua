local M = {}

function M.setup(local_plugin)
    local oil = local_plugin("oil.nvim", "oil")
    if oil then
        oil.setup({ columns = { "permissions", "size", "mtime" } })
        vim.keymap.set("n", "-", oil.open, { desc = "Explorar carpeta con Oil" })
    end

    local snacks = local_plugin("snacks.nvim", "snacks")
    if not snacks then
        return
    end

    local windows = vim.fn.has("win32") == 1
    local bin = vim.fs.joinpath(vim.fn.stdpath("config"), "bin")
    if windows then
        vim.env.NoDefaultCurrentDirectoryInExePath = "1"
    end
    if vim.fn.executable(vim.fs.joinpath(bin, windows and "rg.exe" or "rg")) == 1 then
        vim.env.PATH = bin .. (windows and ";" or ":") .. (vim.env.PATH or "")
    end

    local function with_ripgrep(source)
        return function()
            if vim.fn.executable("rg") ~= 1 then
                vim.notify("Para buscar en carpetas, coloca Ripgrep en " .. bin, vim.log.levels.WARN)
                return
            end
            return snacks.picker.pick(source)
        end
    end

    local files = with_ripgrep("files")
    local grep = with_ripgrep("grep")
    local function recent()
        snacks.picker.recent()
    end
    local function themes()
        snacks.picker.colorschemes()
    end

    snacks.setup({
        picker = {
            icons = { files = { enabled = false } },
            sources = { files = { cmd = "rg" }, grep = { regex = false } },
        },
        dashboard = {
            preset = {
                header = "Neovim Docs\nMarkdown y Typst",
                keys = {
                    { key = "n", desc = "Nueva nota", action = ":enew | startinsert" },
                    { key = "f", desc = "Buscar archivo", action = files },
                    { key = "g", desc = "Buscar texto", action = grep },
                    { key = "r", desc = "Archivos recientes", action = recent },
                    { key = "o", desc = "Explorar carpeta", action = ":Oil", enabled = oil ~= nil },
                    { key = "t", desc = "Cambiar tema", action = themes },
                    { key = "q", desc = "Salir", action = ":qa" },
                },
            },
            sections = { { section = "header" }, { section = "keys", gap = 1, padding = 1 } },
        },
    })

    local maps = {
        ff = { files, "Buscar archivos" },
        fw = { grep, "Buscar texto en la carpeta" },
        fb = {
            function()
                snacks.picker.buffers()
            end,
            "Buscar buffers",
        },
        fo = { recent, "Archivos recientes" },
        fz = {
            function()
                snacks.picker.lines()
            end,
            "Buscar en el documento",
        },
        th = { themes, "Cambiar tema" },
    }
    for keys, map in pairs(maps) do
        vim.keymap.set("n", "<leader>" .. keys, map[1], { desc = map[2] })
    end
end

return M
