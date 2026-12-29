---CLI de IA propias. Se guardan fuera del repositorio, en la carpeta de datos de Neovim.
local M = {}
local path = vim.fs.joinpath(vim.fn.stdpath("data"), "ai_cli.json")

local function read()
    return vim.uv.fs_stat(path) and vim.json.decode(table.concat(vim.fn.readfile(path), "\n")) or {}
end

-- La consola recibe el comando tal como se escribió, con sus comillas y argumentos.
local function tool(command)
    if vim.fn.has("win32") == 1 then
        return { cmd = { "cmd.exe", "/s", "/c", '"' .. command .. '"' } }
    end
    return { cmd = { "sh", "-c", command } }
end

function M.tools()
    local ok, commands = pcall(read)
    if not ok then
        vim.notify("No se pudo leer " .. path .. ": " .. commands, vim.log.levels.ERROR)
        return {}
    end
    return vim.tbl_map(tool, commands)
end

function M.add()
    vim.ui.input({ prompt = "Comando de la CLI de IA: " }, function(command)
        command = vim.trim(command or "")
        if command == "" then
            return
        end
        local program = command:match('^"([^"]+)"') or command:match("^%S+")
        vim.ui.input({ prompt = "Nombre: ", default = vim.fn.fnamemodify(program, ":t:r") }, function(name)
            name = vim.trim(name or "")
            if name == "" then
                return
            end
            local commands = read()
            commands[name] = command
            vim.fn.writefile({ vim.json.encode(commands) }, path)
            require("sidekick.config").cli.tools[name] = tool(command)
            require("sidekick.cli").toggle({ name = name, focus = true })
        end)
    end)
end

return M
