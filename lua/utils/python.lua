local M = {}

local function path_in(directory, relative)
    return vim.fs.normalize(directory:gsub("/$", "") .. "/" .. relative, { expand_env = false })
end

local function windows_python_available(path)
    local normalized = vim.fs.normalize(path, { expand_env = false }):lower()
    if not normalized:match("/microsoft/windowsapps/python3?%.exe$") then
        return true
    end

    -- A Store redirect can be present before Python is installed.
    local ok, result = pcall(function()
        return vim.system({ path, "--version" }, { text = true }):wait(1000)
    end)
    return ok and result.code == 0
end

local function from_path(windows)
    local search_cwd = vim.env.NoDefaultCurrentDirectoryInExePath
    if windows then
        vim.env.NoDefaultCurrentDirectoryInExePath = "1"
    end
    local candidates = { vim.fn.exepath("python3"), vim.fn.exepath("python") }
    if windows then
        vim.env.NoDefaultCurrentDirectoryInExePath = search_cwd
    end
    for _, path in ipairs(candidates) do
        if path ~= "" and (not windows or windows_python_available(path)) then
            return path
        end
    end
end

---VIRTUAL_ENV, después cada nombre de entorno subiendo desde el directorio actual, y al final PATH.
function M.path()
    local windows = vim.fn.has("win32") == 1
    local interpreter = windows and "Scripts/python.exe" or "bin/python"
    local active = vim.env.VIRTUAL_ENV
    if active and active ~= "" then
        local path = path_in(active, interpreter)
        if vim.fn.executable(path) == 1 then
            return path
        end
    end

    for _, name in ipairs({ ".venv", "venv", ".virtualenv", "env", ".env" }) do
        local directory, previous = path_in(vim.fn.getcwd(), "."), nil
        while directory ~= previous do
            local path = path_in(directory, name .. "/" .. interpreter)
            if vim.fn.executable(path) == 1 then
                return path
            end
            directory, previous = path_in(directory, ".."), directory
        end
    end

    return from_path(windows)
end

vim.api.nvim_create_user_command("PythonPath", function()
    local path = vim.g.python3_host_prog
    vim.notify(path and ("Python host: " .. path) or "No se encontró un intérprete de Python.", vim.log.levels.INFO)
end, {})

return M
