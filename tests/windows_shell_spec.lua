vim.opt.rtp:prepend(vim.fn.getcwd())
local shell = require("utils.windows_shell")
local root = assert(vim.uv.fs_mkdtemp(vim.fn.tempname() .. "-shell-XXXXXX"))
vim.env.LOCALAPPDATA = root

local installed = 1
vim.fn.executable = function(name)
    return name == "pwsh" and installed or 0
end
assert(shell()[1] == "pwsh", "a regular PowerShell 7 opens directly")

installed = 0
assert(shell()[1] == "powershell", "Windows PowerShell is the fallback")

-- Un enlace roto se comporta como el alias de la tienda: existe, pero no se puede seguir.
local apps = vim.fs.joinpath(root, "Microsoft", "WindowsApps")
vim.fn.mkdir(apps, "p")
assert(vim.uv.fs_symlink(vim.fs.joinpath(root, "missing.exe"), vim.fs.joinpath(apps, "pwsh.exe")))
assert(vim.deep_equal(shell(), { "cmd.exe", "/c", "pwsh", "-NoLogo" }), "the Store alias opens through cmd")

vim.fn.delete(root, "rf")
print("windows shell checks passed")
