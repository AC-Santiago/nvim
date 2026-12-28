---PowerShell 7 si está instalada; si no, la que trae Windows.
return function()
    if vim.fn.executable("pwsh") == 1 then
        return { "pwsh", "-NoLogo" }
    end
    -- La de Microsoft Store es un alias que Neovim no reconoce como ejecutable, pero cmd sí lo abre.
    local alias = vim.fs.joinpath(vim.env.LOCALAPPDATA or "", "Microsoft", "WindowsApps", "pwsh.exe")
    if vim.uv.fs_lstat(alias) then
        return { "cmd.exe", "/c", "pwsh", "-NoLogo" }
    end
    return { "powershell", "-NoLogo" }
end
