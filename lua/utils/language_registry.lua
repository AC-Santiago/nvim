local M = {}

-- nvim-dap no se carga en Windows: sus adaptadores no deben figurar como faltantes.
local function active_roles()
    local roles = { "lsp", "format", "lint" }
    if vim.fn.has("win32") == 0 then
        roles[#roles + 1] = "dap"
    end
    return roles
end

local function windows_web_choices(languages, profiles)
    local choices = {}
    if vim.fn.has("win32") == 0 then
        return choices
    end
    local tools = require("utils.language_tools")
    for id in pairs(tools.windows_web) do
        choices[id] = { node_entry = (languages.windows_web_entries or {})[id] }
    end
    for _, profile in ipairs(profiles) do
        if profile == "base" or languages.is_enabled(profile) then
            local config = languages.get_config(profile)
            for _, role in ipairs(active_roles()) do
                for _, tool in ipairs(config[role] or {}) do
                    local choice = choices[tool.id]
                    if choice and tool.executable ~= nil then
                        if
                            choice.node_entry ~= nil
                            or (choice.executable ~= nil and choice.executable ~= tool.executable)
                        then
                            choice.override_conflict = true
                        end
                        choice.executable = tool.executable
                    end
                end
            end
        end
    end
    return choices
end

function M.inventory()
    local languages = require("configs.languages")
    local profiles = vim.tbl_keys(languages.configs)
    table.sort(profiles)

    local choices = windows_web_choices(languages, profiles)
    local records = {}
    for _, profile in ipairs(profiles) do
        local config = languages.get_config(profile)
        local enabled = profile == "base" or languages.is_enabled(profile)
        for _, role in ipairs(active_roles()) do
            for _, tool in ipairs(config[role] or {}) do
                local choice = enabled and choices[tool.id] or nil
                local executable = tool.executable
                if choice then
                    executable = choice.executable
                end
                for _, filetype in ipairs(tool.filetypes or config.filetypes or {}) do
                    records[#records + 1] = {
                        profile = profile,
                        enabled = enabled,
                        role = role,
                        filetype = filetype,
                        id = tool.id,
                        package = tool.package,
                        bin = tool.bin,
                        executable = executable,
                        node_entry = choice and choice.node_entry,
                        override_conflict = choice and choice.override_conflict or nil,
                        options = vim.deepcopy(tool.options or {}),
                        owner = tool.owner,
                        install = tool.install ~= false,
                    }
                end
            end
        end
    end
    return records
end

return M
