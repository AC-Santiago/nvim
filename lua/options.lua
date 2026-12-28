local g, o, opt = vim.g, vim.o, vim.opt
local windows = vim.fn.has("win32") == 1

o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.softtabstop = 4
o.smartindent = true

o.number = true
o.relativenumber = true
o.numberwidth = 2
o.signcolumn = "yes"
o.cursorline = true
o.cursorlineopt = "number"
o.ruler = false

o.termguicolors = true
o.laststatus = 3
o.showmode = false
o.splitkeep = "screen"
o.splitbelow = true
o.splitright = true
o.winborder = "rounded"
o.pumblend = 20
opt.fillchars = { eob = " ", fold = " " }
opt.shortmess:append("sI")

o.foldlevel = 99
o.foldlevelstart = 99
o.foldtext = ""

o.ignorecase = true
o.smartcase = true
o.mouse = "a"
o.clipboard = "unnamedplus"
o.undofile = true
o.timeoutlen = 400
o.updatetime = 250
opt.whichwrap:append("<>[]hl")

g.loaded_node_provider = 0
g.loaded_perl_provider = 0
g.loaded_ruby_provider = 0
g.python3_host_prog = require("utils.python").path()

for _, plugin in ipairs({ "gzip", "matchit", "tarPlugin", "tutor_mode_plugin", "zipPlugin" }) do
    g["loaded_" .. plugin] = 1
end

local mason = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "bin")
vim.env.PATH = mason .. (windows and ";" or ":") .. vim.env.PATH

if vim.fn.executable("dms") == 1 then
    local copy, paste = { "dms", "cl", "copy" }, { "dms", "cl", "paste" }
    g.clipboard = {
        name = "DankShell Clipboard",
        copy = { ["+"] = copy, ["*"] = copy },
        paste = { ["+"] = paste, ["*"] = paste },
        cache_enabled = 0,
    }
end

g.neovide_opacity = 1
g.neovide_normal_opacity = 1
g.neovide_refresh_rate = 144
g.neovide_confirm_quit = true
g.neovide_scale_factor = 1.0
