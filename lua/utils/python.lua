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

function M.path()
    local windows = vim.fn.has("win32") == 1
    local interpreter = windows and "Scripts/python.exe" or "bin/python"
    local venv_path = vim.env.VIRTUAL_ENV
    if venv_path and venv_path ~= "" then
        local venv_python = path_in(venv_path, interpreter)
        if vim.fn.executable(venv_python) == 1 then
            return venv_python
        end
    end

    local cwd = path_in(vim.fn.getcwd(), ".")
    for _, venv_dir in ipairs({ ".venv", "venv", ".virtualenv" }) do
        local directory = cwd
        while directory do
            local path = path_in(directory, venv_dir .. "/" .. interpreter)
            if vim.fn.executable(path) == 1 then
                return path
            end
            local parent = path_in(directory, "..")
            if parent == directory then
                break
            end
            directory = parent
        end
    end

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

return M
