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
        return nil, "unsupported Windows wrapper: " .. wrapper
    end

    if tool.package == "typstyle" then
        return nil, "use the official Typstyle x64 executable as an absolute override instead of " .. wrapper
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
        "repair the Mason package or set an absolute native executable override for "
            .. wrapper
            .. ". If local registry metadata is missing, run :MasonUpdate."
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
        return nil, "Node is required for the Windows web tools: install Node.js and rerun :LanguageToolsInstall"
    end
    local resolved = uv.fs_realpath(found)
    if not resolved or not windows_executable(resolved) then
        return nil, "not a usable Node executable: " .. found
    end
    if workspace and contains(workspace, resolved) then
        return nil, "put a trusted Node installation outside the workspace first on PATH: " .. normalize(resolved)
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
        return nil, "the Node entry override must be an absolute path"
    end
    if not absolute(entry) then
        return nil, "the Node entry override must be an absolute path: " .. entry
    end
    if command_shim(entry) then
        return nil, "the Node entry override must be a Node script, not a command shim: " .. entry
    end
    local resolved = uv.fs_realpath(entry)
    if not resolved or not regular_file(resolved) then
        return nil, "the Node entry override is not a readable file: " .. entry
    end
    if command_shim(resolved) then
        return nil, "the Node entry override resolves to a command shim: " .. normalize(resolved)
    end
    if workspace and contains(workspace, resolved) then
        return nil, "the Node entry override must stay outside the workspace: " .. normalize(resolved)
    end
    return normalize(resolved)
end

-- The approved npm contract: receipt, registered link, manifest and Node entry.
local function web_entry(spec, command)
    local root = uv.fs_realpath(mason_directory(spec.package))
    if not root then
        return nil, "repair the Mason package " .. spec.package .. ": the package directory is missing"
    end
    local receipt = read_json(root, "mason-receipt.json")
    if not receipt then
        return nil, "repair the Mason package " .. spec.package .. ": the Mason receipt is missing or unreadable"
    end
    local version = receipt.schema_version
    if version ~= "1.0" and version ~= "2.0" then
        return nil, "unsupported Mason receipt schema " .. tostring(version) .. " for " .. spec.package
    end
    if receipt.name ~= spec.package then
        return nil, "the Mason receipt declares " .. tostring(receipt.name) .. " instead of " .. spec.package
    end
    local link = M.receipt_link(receipt, command)
    if not link then
        return nil, "the Mason receipt for " .. spec.package .. " does not register " .. command
    end
    local registered = slashes(link)
    if registered ~= "node_modules/.bin/" .. command .. ".cmd" then
        return nil, "unsupported Mason link for " .. command .. ": " .. registered
    end
    local target = uv.fs_realpath(root .. "/" .. registered)
    if not target or not regular_file(target) then
        return nil, "the Mason link target for " .. command .. " is missing"
    end
    if not contains(root, target) then
        return nil, "the Mason link target escapes the package directory: " .. normalize(target)
    end
    local npm_directory = uv.fs_realpath(root .. "/node_modules/" .. spec.npm)
    if not npm_directory then
        return nil, "the npm package " .. spec.npm .. " is missing from " .. spec.package
    end
    if not contains(root, npm_directory) then
        return nil, "the npm package directory escapes the Mason package: " .. normalize(npm_directory)
    end
    local manifest = read_json(npm_directory, "package.json")
    if not manifest then
        return nil, "the npm manifest is missing for " .. spec.npm
    end
    if manifest.name ~= spec.npm then
        return nil, "the npm manifest declares " .. tostring(manifest.name) .. " instead of " .. spec.npm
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
        return nil, "the npm manifest does not register the command " .. command
    end
    local entry = uv.fs_realpath(npm_directory .. "/" .. value)
    if not entry then
        return nil, "the Node entry for " .. command .. " is missing: " .. value
    end
    if not contains(npm_directory, entry) then
        return nil, "the Node entry escapes the npm package directory: " .. normalize(entry)
    end
    if command_shim(value) or command_shim(entry) or not regular_file(entry) then
        return nil, "the Node entry is not a readable file: " .. normalize(entry)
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
            "conflicting overrides for " .. tool.id .. ": keep one Node entry or one native executable",
            "external"
    end
    if tool.node_entry ~= nil then
        if tool.executable ~= nil then
            return nil,
                "conflicting overrides for " .. tool.id .. ": keep one Node entry or one native executable",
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
            return nil, "the executable override must be an absolute path", "external"
        end
        local resolved = uv.fs_realpath(path)
        if not resolved or not windows_executable(resolved) then
            return nil, "not a usable native executable: " .. path, "external"
        end
        return normalize(resolved)
    end
    if tool.package and tool.package ~= spec.package then
        return nil, "the " .. tool.id .. " record must declare the Mason package " .. spec.package, "external"
    end
    if tool.bin and tool.bin ~= spec.command then
        return nil, "the " .. tool.id .. " record must declare the command " .. spec.command, "external"
    end

    local command = spec.command
    local found = find_on_path(command, true)
    if type(found) == "string" and found ~= "" then
        if found:lower():sub(-4) == ".cmd" then
            local wrapper = vim.fn.stdpath("data") .. "/mason/bin/" .. command .. ".cmd"
            if path_key(wrapper) ~= path_key(found) then
                return nil, "unsupported Windows wrapper: " .. found, "unavailable"
            end
            local node, node_reason = node_executable(workspace)
            if not node then
                return nil, node_reason, "external"
            end
            local entry, reason = web_entry(spec, command)
            if not entry then
                return nil, reason .. ". Repair the Mason package or configure an external Node entry.", "unavailable"
            end
            return node, nil, nil, entry
        end
        local resolved = uv.fs_realpath(found)
        if not resolved or not windows_executable(resolved) then
            return nil, "not a usable native executable: " .. found, "unavailable"
        end
        if workspace and contains(workspace, resolved) then
            return nil,
                "workspace-local executable requires an absolute override: " .. normalize(resolved),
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
            "cannot check the Mason package state for " .. spec.package .. ": " .. tostring(state),
            "unavailable"
    end
    if state then
        return nil,
            "repair the Mason package " .. spec.package .. ": the package is installed without a usable " .. command,
            "unavailable"
    end
    local original_shell = vim.o.shell
    vim.o.shell = "powershell"
    local npm = find_on_path("npm", true)
    vim.o.shell = original_shell
    if type(npm) ~= "string" or npm == "" then
        return nil,
            "npm is required to provision the Mason package "
                .. spec.package
                .. ": install Node.js and rerun :LanguageToolsInstall",
            "external"
    end
    local npm_resolved = uv.fs_realpath(npm)
    local extension = npm_resolved and npm_resolved:lower():match("%.[%w]+$")
    if
        not npm_resolved
        or not regular_file(npm_resolved)
        or (extension ~= ".exe" and extension ~= ".cmd" and extension ~= ".bat")
    then
        return nil, "not a usable npm command: " .. npm, "external"
    end
    if workspace and contains(workspace, npm_resolved) then
        return nil,
            "put a trusted npm installation outside the workspace first on PATH: " .. normalize(npm_resolved),
            "external"
    end
    return nil, "not found on PATH: " .. command, "missing"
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
            return nil, "the executable override must be an absolute path"
        end
    else
        bin = bin or static_bin(tool)
        if type(bin) ~= "string" or bin == "" then
            return nil, "configure `bin` for the dynamic command " .. tool.id
        end
        path = find_on_path(bin, windows)
        if path == "" then
            return nil, "not found on PATH: " .. bin, "missing"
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
        return nil, "not a usable native executable: " .. path
    end
    return normalize(resolved)
end

function M.command(tool, workspace)
    local web = vim.fn.has("win32") == 1 and windows_web[tool.id]
    if web then
        local root = workspace_root(workspace or vim.fn.getcwd())
        if not root then
            return nil, "cannot resolve workspace: " .. tostring(workspace), "unavailable"
        end
        local path, reason, status, entry = resolve_web(tool, web, root)
        if entry and contains(root, entry) then
            return nil, "the Node entry must stay outside the workspace: " .. entry, "unavailable"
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
            return nil, "cannot resolve workspace: " .. tostring(workspace)
        end
        if contains(root, path) then
            return nil, "workspace-local executable requires an absolute override: " .. path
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
