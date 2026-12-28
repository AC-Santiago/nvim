vim.opt.rtp:prepend(vim.fn.getcwd())

local root = assert(vim.uv.fs_realpath(assert(vim.uv.fs_mkdtemp(vim.fn.tempname() .. "-python-XXXXXX"))))
local project = root .. "/a/b"
vim.fn.mkdir(project, "p")
vim.cmd.cd(vim.fn.fnameescape(project))

local windows = false
local has = vim.fn.has
vim.fn.has = function(feature)
    if feature == "win32" then
        return windows and 1 or 0
    end
    return has(feature)
end

local executables, on_path = {}, {}
vim.fn.executable = function(path)
    return executables[path] and 1 or 0
end
vim.fn.exepath = function(name)
    return on_path[name] or ""
end
local store_works = false
vim.system = function()
    return {
        wait = function()
            return { code = store_works and 0 or 9009 }
        end,
    }
end

local python = require("utils.python")
local function expect(expected)
    local actual = python.path()
    assert(actual == expected, ("expected %s, got %s"):format(expected, actual))
end
local function add(path)
    executables[path] = true
    expect(path)
end

vim.env.VIRTUAL_ENV = nil
expect(nil)
on_path.python = "/usr/bin/python"
expect("/usr/bin/python")
on_path.python3 = "/usr/bin/python3"
expect("/usr/bin/python3")

add(root .. "/.env/bin/python")
add(root .. "/env/bin/python")
add(root .. "/a/.virtualenv/bin/python")
add(root .. "/venv/bin/python")
add(project .. "/venv/bin/python")
add(root .. "/.venv/bin/python")
add(project .. "/.venv/bin/python")
vim.env.VIRTUAL_ENV = root .. "/missing"
expect(project .. "/.venv/bin/python")
vim.env.VIRTUAL_ENV = root .. "/active/"
add(root .. "/active/bin/python")

windows, executables = true, {}
local store = "C:/Users/me/AppData/Local/Microsoft/WindowsApps/python3.exe"
on_path = { python3 = store, python = "C:/Python/python.exe" }
expect("C:/Python/python.exe")
store_works = true
expect(store)
add(project .. "/.venv/Scripts/python.exe")

local message
vim.notify = function(text)
    message = text
end
vim.g.python3_host_prog = "/usr/bin/python3"
vim.cmd.PythonPath()
assert(message == "Python host: /usr/bin/python3")

vim.fn.delete(root, "rf")
print("python interpreter checks passed")
