local M = {}

local function start(event)
    if not pcall(vim.treesitter.start, event.buf) then
        return
    end
    local window = vim.wo[0][0]
    window.foldmethod = "expr"
    window.foldexpr = "v:lua.vim.treesitter.foldexpr()"
    -- Sin consulta de indentación, nvim-treesitter devolvería siempre 0.
    if vim.treesitter.query.get(vim.treesitter.get_parser(event.buf):lang(), "indents") then
        vim.bo[event.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
end

function M.setup()
    vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("LanguageTreesitter", { clear = true }),
        callback = start,
    })
    local prebuilt = require("utils.windows_parsers")
    if prebuilt.enabled() then
        vim.api.nvim_create_autocmd("UIEnter", {
            once = true,
            callback = vim.schedule_wrap(function()
                prebuilt.install(M.missing())
            end),
        })
    end
end

---Parsers declarados por los perfiles activos que faltan o perdieron sus consultas.
function M.missing()
    local config = require("nvim-treesitter.config")
    local installed, queries = config.get_installed("parsers"), config.get_install_dir("queries")
    return vim.iter(require("configs.languages").collect("parsers"))
        :filter(function(parser)
            -- Las consultas son enlaces al directorio del plugin y se rompen si este cambia de sitio.
            local provided = #vim.api.nvim_get_runtime_file("runtime/queries/" .. parser, false) > 0
            local broken = provided and not vim.uv.fs_stat(vim.fs.joinpath(queries, parser))
            return broken or not vim.list_contains(installed, parser)
        end)
        :totable()
end

return M
