---`:checkhealth configs`: requisitos del README y herramientas de los lenguajes activos.
local M = {}
local health = vim.health
local windows = vim.fn.has("win32") == 1

local function installed(names)
    return vim.iter(names):find(function(name)
        return vim.fn.executable(name) == 1
    end)
end

---@param report fun(message: string) `health.error` si es imprescindible, `health.warn` o `health.info` si no
local function program(names, purpose, report)
    local found = installed(names)
    if found then
        health.ok(("%s: %s"):format(found, purpose))
    else
        report(("Falta %s: %s"):format(table.concat(names, " o "), purpose))
    end
end

local function requirements()
    health.start("Requisitos")
    if vim.fn.has("nvim-0.12") == 1 then
        health.ok(("Neovim %d.%d.%d"):format(vim.version().major, vim.version().minor, vim.version().patch))
    else
        health.error("Hace falta Neovim 0.12 o posterior")
    end
    program({ "git" }, "descarga los plugins", health.error)
    program({ "rg" }, "busca archivos y texto", health.warn)
    if not require("utils.windows_parsers").enabled() then
        for _, names in ipairs({ { "tree-sitter" }, { "tar" }, { "curl" }, { "cc", "gcc", "clang", "cl" } }) do
            program(names, "compila los parsers de Tree-sitter", health.warn)
        end
    end
    local python = require("utils.python").path()
    -- En Debian y Ubuntu, ensurepip viene aparte, en python3-venv.
    if python and vim.system({ python, "-c", "import venv, ensurepip" }):wait(5000).code == 0 then
        health.ok("Python con venv: " .. python)
    else
        health.warn("Falta Python 3 con venv: Mason lo usa para instalar las herramientas de Python")
    end
    if vim.fn.has("clipboard") == 1 then
        health.ok("Portapapeles: " .. vim.fn["provider#clipboard#Executable"]())
    else
        health.warn("Sin portapapeles del sistema: instala wl-clipboard o xclip")
    end
    health.info("Nerd Font: si \u{e62f} no se ve como el logo de Neovim, el terminal no la usa")
end

local function optional()
    health.start("Opcionales")
    if not windows then
        program({ "luacheck" }, "da los diagnósticos de Lua", health.info)
    end
    program({ "lazygit" }, "abre Git con <leader>lg", health.info)
    program({ "node" }, "necesario para Copilot y las herramientas web", health.info)
    program({ "gh" }, "busca issues y pull requests", health.info)
    program({ "zn" }, "abre y crea notas de ZenNotes", health.info)
    if not windows then
        program({ "magick", "convert" }, "muestra imágenes que no sean PNG", health.info)
    end
end

local function languages()
    health.start("Lenguajes activos")
    for _, name in ipairs({ "nvim-lspconfig", "conform.nvim", "nvim-lint" }) do
        require("pack").load(name) -- definen el comando de las herramientas sin `bin`
    end
    local tools = require("utils.language_tools")
    local seen, missing = {}, 0
    for _, record in ipairs(require("utils.language_registry").inventory()) do
        local key = record.profile .. record.role .. record.id
        if record.enabled and not seen[key] then
            seen[key] = true
            local path, reason = tools.command(record, vim.fn.getcwd())
            if not path then
                missing = missing + 1
                health.warn(("%s (%s): %s"):format(record.id, record.profile, reason))
            end
        end
    end
    local parsers = require("configs.treesitter").missing()
    if #parsers > 0 then
        health.warn("Faltan parsers de Tree-sitter: " .. table.concat(parsers, ", "))
    end
    if missing + #parsers > 0 then
        health.info("Ejecuta :LanguageToolsInstall para instalar lo que falte")
    else
        health.ok(table.concat(require("configs.languages").active(), ", ") .. ": todo instalado")
    end
end

function M.check()
    requirements()
    optional()
    languages()
end

return M
