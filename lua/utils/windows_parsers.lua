---Parsers de Tree-sitter ya compilados para Windows x64, donde puede no haber CLI ni compilador de C.
local M = {}

-- Commit fijo: cada versión nueva borra las anteriores de la rama principal.
local source =
    "https://raw.githubusercontent.com/lumen-oss/rocks-binaries/3cadc7370797348d67d8c3fa4303880b93c7d871/tree-sitter-"

---Versión y SHA-256 de cada paquete: un ZIP con `parser/<lenguaje>.dll` y `queries/<lenguaje>/`.
M.packages = {
    bash = { "0.0.50-1", "87fa492eb9b7574211bac5c8a08cd2900b3d35ac978718563a7c3c5a01ac2116" },
    fish = { "0.0.33-1", "56d8567c686911dff2fc79417583e51606db820a2795e33b5128f152c9df5693" },
    luadoc = { "0.0.30-1", "aaa8dc5e8b3e31b31efae8fddfb9c5599a428a31f2677153d01c5dd88e526f03" },
    ninja = { "0.0.30-1", "52002524221ac638dad80fd27e23a4f7b7e3e2d54b3ef84ee80ddc8a06fd4ec9" },
    printf = { "0.0.33-1", "7e2db08117f9d87604a043716cd7725c4b3211fd5f39254a458ebbeeb022f449" },
    python = { "0.0.56-1", "8bdb7c728e4f25526224dbf6fac7da070f949f91cca6c0d0032c2ba35476abdb" },
    rst = { "0.0.33-1", "a5e1107b66c36f48574147616f3f8a9d24c8f131465f371fcba82d0774230e5a" },
    toml = { "0.0.31-1", "b52357a8664f28a115af7c4323f3dbfb020b65bf86595ffa48365fa24de53849" },
    typst = { "0.0.38-1", "e710b4c9c652fd4c2ace47cecb09cd6fa21b932e923b282faa3772207db17a5b" },
    yaml = { "0.0.38-1", "5818707bd6eb305534bf4751fbab979110388f75a89943cbcb76c78b506464ec" },
}

local installing = {}

function M.enabled()
    return vim.fn.has("win32") == 1 and jit.arch == "x64" and vim.fn.executable("tree-sitter") ~= 1
end

---Cuenta también los que trae Neovim, como lua y markdown.
local function available(parser)
    return #vim.api.nvim_get_runtime_file("parser/" .. parser .. ".*", false) > 0
        and #vim.api.nvim_get_runtime_file("queries/" .. parser .. "/highlights.scm", false) > 0
end

---Llama a los programas de Windows por su ruta: el `tar` de Git no abre archivos ZIP.
local function run(program, arguments, done)
    local command = { vim.fs.joinpath(vim.env.SystemRoot, "System32", program), unpack(arguments) }
    local ok, failure = pcall(vim.system, command, { text = true }, function(result)
        local reason = vim.trim(result.stderr or "")
        if result.code == 0 then
            done()
        else
            done(reason ~= "" and reason or ("%s terminó con el código %d"):format(program, result.code))
        end
    end)
    if not ok then
        done(tostring(failure))
    end
end

local function fetch(parser, done)
    local version, checksum = unpack(M.packages[parser])
    local url = source .. parser .. "-" .. version .. ".win32-x86_64.rock"
    local archive = vim.fn.tempname()
    local extracted = vim.schedule_wrap(function(failure)
        if failure then
            return done(failure)
        end
        -- Una política del equipo puede bloquear la DLL aunque se haya copiado.
        local ok, loaded, reason = pcall(vim.treesitter.language.add, parser)
        done(not (ok and loaded) and tostring(ok and reason or loaded) or nil)
    end)
    local downloaded = vim.schedule_wrap(function(failure)
        if failure then
            return done(failure)
        end
        if vim.fn.sha256(vim.fn.readblob(archive)) ~= checksum then
            return done("el archivo descargado no coincide con su SHA-256")
        end
        local site = vim.fs.joinpath(vim.fn.stdpath("data"), "site")
        run("tar.exe", { "-xf", archive, "-C", site, "parser/" .. parser .. ".dll", "queries/" .. parser }, extracted)
    end)
    run("curl.exe", { "-fsSL", "--connect-timeout", "10", "--max-time", "120", "-o", archive, url }, downloaded)
end

---Activa Tree-sitter en los archivos que ya estaban a la vista.
local function refresh()
    for _, window in ipairs(vim.api.nvim_list_wins()) do
        local buffer = vim.api.nvim_win_get_buf(window)
        if not vim.treesitter.highlighter.active[buffer] then
            vim.api.nvim_win_call(window, function()
                vim.api.nvim_exec_autocmds("FileType", { group = "LanguageTreesitter", buffer = buffer })
            end)
        end
    end
end

---Descarga en segundo plano los parsers de `missing` que no estén disponibles.
---@param missing string[]
---@return string[] unsupported Los que no tienen paquete
function M.install(missing)
    local queue, unsupported = {}, {}
    for _, parser in ipairs(missing) do
        if not available(parser) and not installing[parser] then
            table.insert(M.packages[parser] and queue or unsupported, parser)
        end
    end
    if #queue == 0 then
        return unsupported
    end

    vim.notify("Descargando parsers de Tree-sitter: " .. table.concat(queue, ", "))
    local pending, failures = #queue, {}
    for _, parser in ipairs(queue) do
        installing[parser] = true
        fetch(parser, function(failure)
            installing[parser] = nil
            pending = pending - 1
            if failure then
                failures[#failures + 1] = parser .. ": " .. failure
            end
            if pending > 0 then
                return
            end
            refresh()
            if #failures > 0 then
                local message = "No se pudieron instalar parsers de Tree-sitter.\n" .. table.concat(failures, "\n")
                vim.notify(message, vim.log.levels.WARN)
            else
                vim.notify("Parsers de Tree-sitter instalados.")
            end
        end)
    end
    return unsupported
end

return M
