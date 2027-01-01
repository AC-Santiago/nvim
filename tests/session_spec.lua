vim.opt.rtp:prepend(vim.fn.getcwd())
local root = vim.uv.fs_realpath(vim.fn.fnamemodify(vim.fn.tempname(), ":h")) .. "/sesión & 100%"
local stdpath = vim.fn.stdpath
vim.fn.stdpath = function(name)
    return name == "state" and root .. "/state" or stdpath(name)
end
local function project(name)
    vim.fn.mkdir(root .. "/" .. name, "p")
    vim.cmd.cd(vim.fn.fnameescape(root .. "/" .. name))
end
local notices = {}
vim.notify = function(message)
    notices[#notices + 1] = message
end

local session = require("utils.session")
project("uno")
session.save()
assert(not session.exists(), "an empty editor leaves no session")
session.restore()
assert(#notices == 1, "a missing session is reported")

vim.fn.writefile({ "a", "b", "c", "d" }, "a b.txt")
vim.fn.writefile({ "x" }, "otro.txt")
vim.cmd.edit("otro.txt")
vim.cmd.edit(vim.fn.fnameescape("a b.txt"))
vim.api.nvim_win_set_cursor(0, { 3, 0 })
session.save()
assert(session.exists())

project("dos")
assert(not session.exists(), "each directory has its own session")
project("uno")
vim.cmd("%bwipeout!")
session.restore()
assert(vim.fs.basename(vim.api.nvim_buf_get_name(0)) == "a b.txt" and vim.api.nvim_win_get_cursor(0)[1] == 3)
assert(vim.fn.bufexists("otro.txt") == 1)

-- `nvim archivo` no reemplaza la sesión.
vim.cmd("%bwipeout!")
vim.cmd.args("otro.txt")
session.save()
vim.cmd("%argdelete | %bwipeout!")
session.restore()
assert(vim.fs.basename(vim.api.nvim_buf_get_name(0)) == "a b.txt")

-- Última posición.
require("autocmds")
vim.o.shadafile = root .. "/shada"
vim.o.shada = "'100" -- por defecto no guarda las marcas de /tmp
local function leave()
    vim.cmd("edit otro.txt | wshada! | bwipeout! #")
end
vim.cmd("normal! 4G")
leave()
vim.cmd.edit(vim.fn.fnameescape("a b.txt"))
assert(vim.api.nvim_win_get_cursor(0)[1] == 4, "files reopen at the last position")
vim.fn.mkdir(".git")
vim.fn.writefile({ "a", "b", "c" }, ".git/COMMIT_EDITMSG")
vim.cmd.edit(".git/COMMIT_EDITMSG")
vim.cmd("normal! 3G")
leave()
vim.cmd.edit(".git/COMMIT_EDITMSG")
assert(vim.api.nvim_win_get_cursor(0)[1] == 1, "commit messages start at the top")

vim.cmd.cd("/")
vim.fn.delete(root, "rf")
print("session checks passed")
