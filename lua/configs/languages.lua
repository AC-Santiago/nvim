local windows = vim.fn.has("win32") == 1

local M = {
    python = true,
    rust = not windows,
    typst = true,
    markdown = true,
    html = false,
    css = false,
    javascript = false,
    sql = false,

    windows_web_entries = {},
    configs = {},
}

for _, file in ipairs(vim.api.nvim_get_runtime_file("lua/langs/*.lua", true)) do
    local language = vim.fs.basename(file):gsub("%.lua$", "")
    M.configs[language] = require("langs." .. language)
end

function M.is_enabled(language)
    return M[language] == true
end

function M.get_config(language)
    return M.configs[language] or {}
end

---Perfiles activos en orden estable; `base` siempre lo está.
function M.active()
    local languages = vim.tbl_filter(function(language)
        return language == "base" or M.is_enabled(language)
    end, vim.tbl_keys(M.configs))
    table.sort(languages)
    return languages
end

---Une una lista declarada por cada perfil activo, por ejemplo `parsers` o `plugins`.
function M.collect(field)
    return vim.iter(M.active())
        :map(function(language)
            return M.configs[language][field]
        end)
        :flatten()
        :totable()
end

function M.plugins()
    return M.collect("plugins")
end

return M
