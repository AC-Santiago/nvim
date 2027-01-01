local tools = require("utils.language_tools")
local registry = require("utils.language_registry")

local M = {}
local running = false
local retry = " Revisa :MasonLog y repite :LanguageToolsInstall, o declara una ruta absoluta en `executable`."

function M.report_key(record)
    return ("%s (%s/%s)"):format(record.id, record.profile, record.role)
end

local function command(record, workspace, web_workspace)
    local web = vim.fn.has("win32") == 1 and tools.windows_web[record.id]
    local path, message, status = tools.command(record, web and web_workspace or workspace)
    return path, message, status, web and status == "external"
end

local function requests_for(workspace, web_workspace)
    local requests, report = {}, {}
    for _, record in ipairs(registry.inventory()) do
        if record.enabled then
            local path, message, status, web_external = command(record, workspace, web_workspace)
            if not path then
                if status == "missing" and record.package and record.install ~= false then
                    local request = requests[record.package] or {}
                    request[#request + 1] = record
                    requests[record.package] = request
                else
                    local external = web_external or not record.package or record.install == false
                    report[M.report_key(record)] =
                        { status = external and "external" or "unavailable", message = message }
                end
            end
        end
    end
    return requests, report
end

local function failure_message(detail)
    local message = tostring(detail or "Mason no terminó la operación.")
    local length = vim.fn.strchars(message)
    if length > 1200 then
        message = "… " .. vim.fn.strcharpart(message, length - 1200)
    end
    return message .. retry
end

local function install_package(mason, name, records, workspace, web_workspace, finish)
    local ok, package = pcall(mason.get_package, name)
    if not ok then
        finish("unsupported", ("Mason no tiene el paquete %s."):format(name))
        return
    end
    if package:is_installing() then
        finish("in_progress", "Ya se está instalando. Repite el comando cuando termine.")
        return
    end
    if package:is_installed() then
        finish(
            "unavailable",
            "Está instalado, pero no ofrece un ejecutable válido. Repáralo o declara `executable`."
        )
        return
    end

    if not package:is_installable({}) then
        finish("unsupported", "Mason no lo ofrece para este sistema. Declara una ruta absoluta en `executable`.")
        return
    end

    local started, failure = pcall(
        package.install,
        package,
        {},
        vim.schedule_wrap(function(success, detail)
            if not success then
                finish("failed", failure_message(detail))
                return
            end
            for _, record in ipairs(records) do
                local path, message, _, web_external = command(record, workspace, web_workspace)
                if not path then
                    finish(web_external and "external" or "unavailable", message)
                    return
                end
            end
            finish("installed")
        end)
    )
    if not started then
        finish("failed", failure_message(failure))
    end
end

function M.run(workspace, complete, web_workspace)
    if running then
        return false
    end
    local requests, report = requests_for(workspace, web_workspace)
    running = true
    local remaining = vim.tbl_count(requests)
    local function finish()
        running = false
        complete(report)
    end
    if remaining == 0 then
        vim.schedule(finish)
        return true
    end

    local function process(success, detail)
        for name, records in pairs(requests) do
            local finished = false
            local function package_finished(status, message)
                if finished then
                    return
                end
                finished = true
                report[name] = { status = status, message = message }
                remaining = remaining - 1
                if remaining == 0 then
                    finish()
                end
            end
            if success then
                local ok, failure = pcall(
                    install_package,
                    require("mason-registry"),
                    name,
                    records,
                    workspace,
                    web_workspace,
                    package_finished
                )
                if not ok then
                    package_finished("failed", failure_message(failure))
                end
            else
                package_finished("failed", "No se pudo actualizar el registro de Mason. " .. failure_message(detail))
            end
        end
    end

    local ok, failure = pcall(function()
        require("mason-registry").refresh(vim.schedule_wrap(process))
    end)
    if not ok then
        vim.schedule(function()
            process(false, failure)
        end)
    end
    return true
end

return M
