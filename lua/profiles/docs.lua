local M = {}

local function local_plugin(package_name, module)
    local path = vim.fs.joinpath(vim.fn.stdpath("config"), "pack", "docs", "opt", package_name)
    local entry = vim.fs.joinpath(path, "lua", module:gsub("%.", "/"), "init.lua")
    if vim.uv.fs_stat(entry) then
        vim.opt.runtimepath:prepend(path)
        return require(module)
    end
end

local function tool_path(name)
    local extension = vim.fn.has("win32") == 1 and ".exe" or ""
    return vim.fs.joinpath(vim.fn.stdpath("data"), "bin", name .. extension)
end

local function setup_language_tools()
    local blink = local_plugin("blink.cmp", "blink.cmp")
    if blink then
        blink.setup({
            enabled = function()
                return vim.bo.filetype == "markdown" or vim.bo.filetype == "typst"
            end,
            fuzzy = { implementation = "lua" },
            keymap = { preset = "enter" },
            sources = { default = { "lsp", "path", "buffer" } },
            completion = {
                list = { selection = { preselect = false, auto_insert = false } },
                menu = { draw = { columns = { { "label", "label_description" }, { "kind" } } } },
            },
        })
    end

    local capabilities = blink and blink.get_lsp_capabilities()
    for name, executable in pairs({ markdown_oxide = "markdown-oxide", tinymist = "tinymist" }) do
        local path = tool_path(executable)
        if vim.fn.executable(path) == 1 then
            vim.lsp.config(name, { cmd = { path }, capabilities = capabilities })
            vim.lsp.enable(name)
        end
    end
end

function M.setup()
    vim.g.mapleader = " "
    vim.o.loadplugins = false
    vim.g.loaded_node_provider = 0
    vim.g.loaded_perl_provider = 0
    vim.g.loaded_python3_provider = 0
    vim.g.loaded_ruby_provider = 0
    vim.o.termguicolors = true
    vim.cmd.colorscheme("docs-toby")
    setup_language_tools()
    require("profiles.docs_ui").setup(local_plugin)
end

function M.prose()
    vim.bo.spelllang = "es"
    local window = vim.wo[0][0]
    window.spell = true
    window.wrap = true
    window.linebreak = true
    if vim.bo.filetype == "markdown" then
        window.conceallevel = 2
    end
    vim.b.undo_ftplugin = (vim.b.undo_ftplugin or "") .. "\nsetlocal spelllang< spell< wrap< linebreak< conceallevel<"
end

local function open_pdf(pdf, windows)
    local options
    if windows then
        local system_root = vim.env.SystemRoot
        if not system_root or system_root == "" then
            vim.notify("No se encontró el Explorador de Windows. PDF: " .. pdf, vim.log.levels.WARN)
            return
        end
        options = { cmd = { vim.fs.joinpath(system_root, "explorer.exe") } }
    end

    local ok, process, message = pcall(vim.ui.open, pdf, options)
    if not ok or not process then
        local reason = ok and message or process
        vim.notify(("Abre el PDF manualmente: %s\n%s"):format(pdf, reason or ""), vim.log.levels.WARN)
        return
    end
    vim.notify("Vista previa PDF: " .. pdf)
end

function M.typst_preview(buffer)
    local name = vim.api.nvim_buf_get_name(buffer)
    local source = vim.uv.fs_realpath(name)
    if
        vim.bo[buffer].modified
        or not name:lower():match("%.typ$")
        or not source
        or vim.fn.filereadable(source) ~= 1
    then
        vim.notify("Guarda el archivo .typ con :write antes de abrir la vista previa.", vim.log.levels.WARN)
        return
    end

    local windows = vim.fn.has("win32") == 1
    local executable = tool_path("typst")
    if vim.fn.executable(executable) ~= 1 then
        vim.notify(
            "Para activar la vista previa, copia el ejecutable oficial de Typst en " .. executable,
            vim.log.levels.WARN
        )
        return
    end

    local pdf = vim.fn.tempname() .. ".pdf"
    local ok, failure = pcall(
        vim.system,
        { executable, "compile", source, pdf },
        { cwd = vim.fs.dirname(source), text = true },
        vim.schedule_wrap(function(result)
            if result.code ~= 0 then
                local detail = vim.trim(result.stderr or "")
                local reason = detail ~= "" and detail or ("Código de salida %d"):format(result.code)
                vim.notify("Typst no pudo compilar el documento.\n" .. reason, vim.log.levels.ERROR)
                return
            end
            open_pdf(pdf, windows)
        end)
    )
    if not ok then
        vim.notify("No se pudo ejecutar Typst.\n" .. tostring(failure), vim.log.levels.ERROR)
    end
end

return M
