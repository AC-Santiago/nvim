local M = {}
local uv = vim.uv

-- Approved Windows web contract: tool id, Mason package, npm package and registered command.
local windows_web = {
    html = { package = "html-lsp", npm = "vscode-langservers-extracted", command = "vscode-html-language-server" },
    cssls = { package = "css-lsp", npm = "vscode-langservers-extracted", command = "vscode-css-language-server" },
    vtsls = { package = "vtsls", npm = "@vtsls/language-server", command = "vtsls" },
    prettier = { package = "prettier", npm = "prettier", command = "prettier" },
    oxlint = { package = "oxlint", npm = "oxlint", command = "oxlint" },
}
M.windows_web = windows_web

local function normalize(path)
    return vim.fs.normalize(path, { expand_env = false })
end

local function path_key(path)
    local normalized = normalize(path):gsub("/+$", "")
    return vim.fn.has("win32") == 1 and normalized:lower() or normalized
end

local function contains(directory, path)
    local root, file = path_key(directory), path_key(path)
    return file == root or vim.startswith(file, root .. "/")
end

local function absolute(path)
    if vim.fn.has("win32") == 1 then
        return path:match("^%a:[/\\]") or path:match("^[/\\][/\\][^/\\]+[/\\][^/\\]+")
    end
    return vim.startswith(path, "/")
end

local function relative_link(path)
    return type(path) == "string" and path ~= "" and not path:match("^[/\\]") and not path:match("^%a:")
end

local function slashes(path)
    return (path:gsub("\\", "/"))
end

local function receipt_field(receipt, key)
    local method = receipt["get_" .. key]
    return type(method) == "function" and method(receipt) or receipt[key]
end

function M.receipt_link(receipt, bin)
    if type(receipt) ~= "table" then
        return nil
    end
    local version = receipt_field(receipt, "schema_version")
    local key = version == "1.0" and bin or version == "2.0" and (bin .. ".cmd")
    local links = receipt_field(receipt, "links")
    local path = key and type(links) == "table" and type(links.bin) == "table" and links.bin[key]
    if relative_link(path) then
        return path
    end
end

local function regular_file(path)
    local stat = uv.fs_stat(path)
    return stat and stat.type == "file" and uv.fs_access(path, "r")
end

local function read_json(directory, name)
    local path = uv.fs_realpath(directory .. "/" .. name)
    if not path or not contains(directory, path) or not regular_file(path) then
        return nil
    end
    local file = io.open(path, "rb")
    if not file then
        return nil
    end
    local data = file:read("*a")
    file:close()
    local ok, value = pcall(vim.json.decode, data)
    return ok and type(value) == "table" and value or nil
end

local function windows_executable(path)
    return path:lower():sub(-4) == ".exe" and vim.fn.executable(path) == 1
end

local function mason_directory(name)
    return vim.fn.stdpath("data") .. "/mason/packages/" .. name
end

local function mason_target(tool, wrapper, bin)
    local directory = uv.fs_realpath(vim.fn.stdpath("data") .. "/mason/bin")
    local parent = uv.fs_realpath(vim.fs.dirname(wrapper))
    if
        not directory
        or not parent
        or path_key(parent) ~= path_key(directory)
        or vim.fs.basename(wrapper):lower() ~= (bin .. ".cmd"):lower()
        or not tool.package
    then
        return nil, "lanzador de Windows no admitido: " .. wrapper
    end

    if tool.package == "typstyle" then
        return nil, "usa el Typstyle x64 oficial: desinstala el de Mason o declara `executable` en lugar de " .. wrapper
    end

    local ok, target = pcall(function()
        local package = require("utils.mason_registry")().get_package(tool.package)
        local root = uv.fs_realpath(package:get_install_path())
        local receipt = package:get_receipt():or_else(nil)
        local link = M.receipt_link(receipt, bin)
        if link then
            local resolved = root and uv.fs_realpath(root .. "/" .. link)
            if resolved and contains(root, resolved) and windows_executable(resolved) then
                return resolved
            end
        end
    end)

    if ok and target then
        return normalize(target)
    end
    return nil,
        "repara el paquete de Mason o declara la ruta absoluta de un ejecutable en lugar de "
            .. wrapper
            .. ". Si faltan los datos del registro local, ejecuta :MasonUpdate"
end

local function find_on_path(bin, windows)
    if not windows then
        -- uv.nvim antepone el entorno del proyecto y taparía las herramientas de Mason.
        local path, active = vim.env.PATH, (vim.env.VIRTUAL_ENV or "") .. "/bin"
        vim.env.PATH = table.concat(
            vim.tbl_filter(function(directory)
                return directory ~= active
            end, vim.split(path or "", ":", { plain = true })),
            ":"
        )
        local found = vim.fn.exepath(bin)
        vim.env.PATH = path
        return found ~= "" and found or vim.fn.exepath(bin)
    end

    local key = "NoDefaultCurrentDirectoryInExePath"
    local previous = vim.env[key]
    vim.env[key] = "1"
    local ok, path = pcall(vim.fn.exepath, bin)
    vim.env[key] = previous
    return ok and path or ""
end

local function workspace_root(workspace)
    if type(workspace) ~= "string" or workspace == "" then
        return nil
    end
    return uv.fs_realpath(workspace)
end

-- The first effective PATH match for node.exe, without the Windows current-directory search.
local function node_executable(workspace)
    local found = find_on_path("node.exe", true)
    if type(found) ~= "string" or found == "" then
        return nil, "las herramientas web de Windows necesitan Node.js: instálalo y repite :LanguageToolsInstall"
    end
    local resolved = uv.fs_realpath(found)
    if not resolved or not windows_executable(resolved) then
        return nil, "no es un ejecutable de Node válido: " .. found
    end
    if workspace and contains(workspace, resolved) then
        return nil, "pon primero en el PATH un Node de confianza fuera del proyecto: " .. normalize(resolved)
    end
    return normalize(resolved)
end

local function command_shim(path)
    local extension = path:lower():match("%.[%w]+$")
    return extension == ".cmd" or extension == ".bat" or extension == ".ps1"
end

-- An explicit external Node entry: absolute, readable and outside the workspace.
local function node_entry(tool, workspace)
    local entry = tool.node_entry
    if type(entry) ~= "string" or entry == "" then
        return nil, "la entrada de Node debe ser una ruta absoluta"
    end
    if not absolute(entry) then
        return nil, "la entrada de Node debe ser una ruta absoluta: " .. entry
    end
    if command_shim(entry) then
        return nil, "la entrada de Node debe ser un script, no un lanzador: " .. entry
    end
    local resolved = uv.fs_realpath(entry)
    if not resolved or not regular_file(resolved) then
        return nil, "la entrada de Node no es un archivo legible: " .. entry
    end
    if command_shim(resolved) then
        return nil, "la entrada de Node apunta a un lanzador: " .. normalize(resolved)
    end
    if workspace and contains(workspace, resolved) then
        return nil, "la entrada de Node debe estar fuera del proyecto: " .. normalize(resolved)
    end
    return normalize(resolved)
end

-- The approved npm contract: receipt, registered link, manifest and Node entry.
local function web_entry(spec, command)
    local root = uv.fs_realpath(mason_directory(spec.package))
    if not root then
        return nil, "repara el paquete de Mason " .. spec.package .. ": falta su carpeta"
    end
    local receipt = read_json(root, "mason-receipt.json")
    if not receipt then
        return nil, "repara el paquete de Mason " .. spec.package .. ": falta su recibo o no se puede leer"
    end
    local version = receipt.schema_version
    if version ~= "1.0" and version ~= "2.0" then
        return nil, "formato de recibo de Mason no admitido, " .. tostring(version) .. ", en " .. spec.package
    end
    if receipt.name ~= spec.package then
        return nil, "el recibo de Mason declara " .. tostring(receipt.name) .. " en lugar de " .. spec.package
    end
    local link = M.receipt_link(receipt, command)
    if not link then
        return nil, "el recibo de Mason de " .. spec.package .. " no registra " .. command
    end
    local registered = slashes(link)
    if registered ~= "node_modules/.bin/" .. command .. ".cmd" then
        return nil, "enlace de Mason no admitido para " .. command .. ": " .. registered
    end
    local target = uv.fs_realpath(root .. "/" .. registered)
    if not target or not regular_file(target) then
        return nil, "falta el destino del enlace de Mason de " .. command
    end
    if not contains(root, target) then
        return nil, "el enlace de Mason sale de la carpeta del paquete: " .. normalize(target)
    end
    local npm_directory = uv.fs_realpath(root .. "/node_modules/" .. spec.npm)
    if not npm_directory then
        return nil, "falta el paquete npm " .. spec.npm .. " en " .. spec.package
    end
    if not contains(root, npm_directory) then
        return nil, "la carpeta del paquete npm sale del paquete de Mason: " .. normalize(npm_directory)
    end
    local manifest = read_json(npm_directory, "package.json")
    if not manifest then
        return nil, "falta el manifiesto npm de " .. spec.npm
    end
    if manifest.name ~= spec.npm then
        return nil, "el manifiesto npm declara " .. tostring(manifest.name) .. " en lugar de " .. spec.npm
    end
    local value
    if type(manifest.bin) == "table" then
        value = manifest.bin[command]
    elseif type(manifest.bin) == "string" then
        local unscoped = spec.npm:match("^@[^/]+/(.+)$") or spec.npm
        if unscoped == command then
            value = manifest.bin
        end
    end
    if not relative_link(value) then
        return nil, "el manifiesto npm no registra el comando " .. command
    end
    local entry = uv.fs_realpath(npm_directory .. "/" .. value)
    if not entry then
        return nil, "falta la entrada de Node de " .. command .. ": " .. value
    end
    if not contains(npm_directory, entry) then
        return nil, "la entrada de Node sale de la carpeta del paquete npm: " .. normalize(entry)
    end
    if command_shim(value) or command_shim(entry) or not regular_file(entry) then
        return nil, "la entrada de Node no es un archivo legible: " .. normalize(entry)
    end
    return normalize(entry)
end

local function static_bin(tool)
    local options = tool.options or {}
    if tool.role == "lsp" then
        local native = vim.lsp.config[tool.id] or {}
        local command = options.cmd or native.cmd
        return type(command) == "table" and command[1] or nil
    end

    local prefix = tool.role == "format" and "conform.formatters." or "lint.linters."
    local ok, native = pcall(require, prefix .. tool.id)
    local explicit = tool.role == "format" and options.command or options.cmd
    local command = explicit or (ok and type(native) == "table" and (native.command or native.cmd))
    return type(command) == "string" and command or nil
end

-- The Windows web route: explicit override, Mason npm wrapper or the local package state.
local function resolve_web(tool, spec, workspace)
    if tool.override_conflict then
        return nil,
            "hay dos rutas declaradas para " .. tool.id .. ": deja la entrada de Node o el ejecutable, no ambos",
            "external"
    end
    if tool.node_entry ~= nil then
        if tool.executable ~= nil then
            return nil,
                "hay dos rutas declaradas para " .. tool.id .. ": deja la entrada de Node o el ejecutable, no ambos",
                "external"
        end
        local entry, reason = node_entry(tool, workspace)
        if not entry then
            return nil, reason, "external"
        end
        local node, node_reason = node_executable(workspace)
        if not node then
            return nil, node_reason, "external"
        end
        return node, nil, nil, entry
    end
    if tool.executable ~= nil then
        local path = tool.executable
        if type(path) ~= "string" or not absolute(path) then
            return nil, "`executable` debe ser una ruta absoluta", "external"
        end
        local resolved = uv.fs_realpath(path)
        if not resolved or not windows_executable(resolved) then
            return nil, "no es un ejecutable válido: " .. path, "external"
        end
        return normalize(resolved)
    end
    if tool.package and tool.package ~= spec.package then
        return nil, tool.id .. " debe declarar el paquete de Mason " .. spec.package, "external"
    end
    if tool.bin and tool.bin ~= spec.command then
        return nil, tool.id .. " debe declarar el comando " .. spec.command, "external"
    end

    local command = spec.command
    local found = find_on_path(command, true)
    if type(found) == "string" and found ~= "" then
        if found:lower():sub(-4) == ".cmd" then
            local wrapper = vim.fn.stdpath("data") .. "/mason/bin/" .. command .. ".cmd"
            if path_key(wrapper) ~= path_key(found) then
                return nil, "lanzador de Windows no admitido: " .. found, "unavailable"
            end
            local node, node_reason = node_executable(workspace)
            if not node then
                return nil, node_reason, "external"
            end
            local entry, reason = web_entry(spec, command)
            if not entry then
                return nil,
                    reason .. ". Repara el paquete de Mason o declara una entrada de Node externa",
                    "unavailable"
            end
            return node, nil, nil, entry
        end
        local resolved = uv.fs_realpath(found)
        if not resolved or not windows_executable(resolved) then
            return nil, "no es un ejecutable válido: " .. found, "unavailable"
        end
        if workspace and contains(workspace, resolved) then
            return nil,
                "el ejecutable está dentro del proyecto; si es de confianza, declara su ruta en `executable`: "
                    .. normalize(resolved),
                "unavailable"
        end
        return normalize(resolved)
    end

    -- The tool command is absent: Node, the local package state and npm decide the outcome.
    local node, node_reason = node_executable(workspace)
    if not node then
        return nil, node_reason, "external"
    end
    local ok, state = pcall(function()
        return require("utils.mason_registry")().is_installed(spec.package)
    end)
    if not ok then
        return nil,
            "no se pudo consultar en Mason el estado de " .. spec.package .. ": " .. tostring(state),
            "unavailable"
    end
    if state then
        return nil,
            "repara el paquete de Mason " .. spec.package .. ": está instalado, pero no ofrece " .. command,
            "unavailable"
    end
    local original_shell = vim.o.shell
    vim.o.shell = "powershell"
    local npm = find_on_path("npm", true)
    vim.o.shell = original_shell
    if type(npm) ~= "string" or npm == "" then
        return nil,
            "Mason necesita npm para instalar " .. spec.package .. ": instala Node.js y repite :LanguageToolsInstall",
            "external"
    end
    local npm_resolved = uv.fs_realpath(npm)
    local extension = npm_resolved and npm_resolved:lower():match("%.[%w]+$")
    if
        not npm_resolved
        or not regular_file(npm_resolved)
        or (extension ~= ".exe" and extension ~= ".cmd" and extension ~= ".bat")
    then
        return nil, "no es un comando npm válido: " .. npm, "external"
    end
    if workspace and contains(workspace, npm_resolved) then
        return nil,
            "pon primero en el PATH un npm de confianza fuera del proyecto: " .. normalize(npm_resolved),
            "external"
    end
    return nil, "no está en el PATH: " .. command, "missing"
end

function M.resolve(tool, workspace)
    local windows = vim.fn.has("win32") == 1
    local spec = windows and windows_web[tool.id] or nil
    if spec then
        return resolve_web(tool, spec, workspace_root(workspace))
    end
    local path, bin = tool.executable, tool.bin
    if path ~= nil then
        if type(path) ~= "string" or not absolute(path) then
            return nil, "`executable` debe ser una ruta absoluta"
        end
    else
        bin = bin or static_bin(tool)
        if type(bin) ~= "string" or bin == "" then
            return nil, "declara `bin`, porque el comando de " .. tool.id .. " es dinámico"
        end
        path = find_on_path(bin, windows)
        if path == "" then
            return nil, "no está en el PATH: " .. bin, "missing"
        end
        if windows and path:lower():sub(-4) == ".cmd" then
            return mason_target(tool, path, bin)
        end
    end

    local resolved = uv.fs_realpath(path)
    if
        not resolved
        or not (windows and windows_executable(resolved) or not windows and vim.fn.executable(resolved) == 1)
    then
        return nil, "no es un ejecutable válido: " .. path
    end
    return normalize(resolved)
end

function M.command(tool, workspace)
    local web = vim.fn.has("win32") == 1 and windows_web[tool.id]
    if web then
        local root = workspace_root(workspace or vim.fn.getcwd())
        if not root then
            return nil, "no se encuentra la carpeta del proyecto: " .. tostring(workspace), "unavailable"
        end
        local path, reason, status, entry = resolve_web(tool, web, root)
        if entry and contains(root, entry) then
            return nil, "la entrada de Node debe estar fuera del proyecto: " .. entry, "unavailable"
        end
        return path, reason, status, entry
    end

    local path, reason, status = M.resolve(tool)
    if not path then
        return nil, reason, status
    end
    if not tool.executable then
        local root = uv.fs_realpath(workspace or vim.fn.getcwd())
        if not root then
            return nil, "no se encuentra la carpeta del proyecto: " .. tostring(workspace)
        end
        if contains(root, path) then
            return nil,
                "el ejecutable está dentro del proyecto; si es de confianza, declara su ruta en `executable`: " .. path
        end
    end
    return path
end

function M.workspace(bufnr, selected, root_markers)
    if selected and selected ~= "" then
        return selected
    end

    local filename = vim.api.nvim_buf_get_name(bufnr or 0)
    if filename == "" then
        return vim.fn.getcwd()
    end
    local markers = vim.iter(root_markers or {}):flatten():totable()
    markers[#markers + 1] = ".git"
    return vim.fs.root(filename, { markers }) or vim.fs.dirname(filename)
end

local web_markers = { "package.json", "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb", "bun.lock" }

function M.web_workspace(bufnr, selected)
    local root = M.workspace(bufnr, selected, web_markers)
    return uv.fs_realpath(root) or root
end

return M
