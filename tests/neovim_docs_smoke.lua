local api = vim.api
local uv = vim.uv

assert(vim.env.NVIM_APPNAME == "nvim-docs", "Run in a disposable nvim-docs profile")
assert(not vim.o.loadplugins, "The docs profile must disable startup plugins")
assert(package.loaded.pack == nil and package.loaded.ui == nil)
assert(vim.fn.exists(":LanguageToolsInstall") == 0)
assert(vim.fn.exists(":PythonPath") == 0)
assert(#api.nvim_get_autocmds({ event = "SpellFileMissing" }) == 0)
for _, name in ipairs({ "site/pack/core", "mason" }) do
    assert(not uv.fs_stat(vim.fs.joinpath(vim.fn.stdpath("data"), name)), name .. " should be absent")
end

local root = assert(uv.fs_mkdtemp(vim.fn.tempname() .. "-documentación de prueba-XXXXXX"))

local function edit(name, contents, filetype)
    local path = vim.fs.joinpath(root, name)
    assert(vim.fn.writefile({ contents }, path) == 0)
    vim.cmd.edit({ args = { path }, magic = { file = false, bar = false } })
    assert(vim.bo.filetype == filetype, "Expected filetype " .. filetype)
    return path
end

local function check_prose()
    assert(vim.wo.spell and vim.wo.wrap and vim.wo.linebreak)
    assert(vim.bo.spelllang == "es")
    assert(vim.fn.spellbadword("documentación")[1] == "")
    assert(vim.fn.spellbadword("ortografíia")[1] == "ortografíia")
end

local markdown = edit("mis notas.md", "# Notas de documentación", "markdown")
check_prose()
assert(vim.wo.conceallevel == 2)
assert(vim.fn.maparg("gO", "n", false, true).buffer == 1)
local line = ("documentación "):rep(25) .. "final"
api.nvim_buf_set_lines(0, 0, -1, false, { line })
vim.cmd.write()
assert(vim.deep_equal(vim.fn.readfile(markdown), { line }), "Visual wrap must preserve the file")

local typst = edit("mi informe.typ", "= Informe de documentación", "typst")
check_prose()
assert(vim.wo.conceallevel == 0)
vim.cmd.write()
assert(vim.deep_equal(vim.fn.readfile(typst), { "= Informe de documentación" }))

local executable = vim.fs.joinpath(vim.fn.stdpath("data"), "bin", vim.fn.has("win32") == 1 and "typst.exe" or "typst")
assert(vim.fn.executable(executable) == 0, "Use a clean profile without Typst for the smoke test")
assert(vim.fn.exists(":TypstPreview") == 2, "Typst buffers need the preview command")
assert(vim.fn.maparg("<Space>tp", "n", false, true).buffer == 1)

local messages, calls, opened = {}, {}, {}
local notify, system, open, is_executable = vim.notify, vim.system, vim.ui.open, vim.fn.executable
vim.notify = function(message)
    messages[#messages + 1] = message
end
vim.system = function(argv, opts, callback)
    calls[#calls + 1] = { argv = argv, cwd = opts.cwd, finish = callback }
end
vim.ui.open = function(path, options)
    if vim.fn.has("win32") == 1 then
        assert(vim.deep_equal(options.cmd, { vim.fs.joinpath(vim.env.SystemRoot, "explorer.exe") }))
    end
    opened[#opened + 1] = path
    return {}
end

vim.bo.modified = true
vim.cmd.TypstPreview()
assert(messages[#messages]:find(":write", 1, true) and #calls == 0)
vim.cmd.write()
vim.cmd.TypstPreview()
assert(messages[#messages]:find(executable, 1, true) and #calls == 0)

vim.fn.executable = function(path)
    return path == executable and 1 or is_executable(path)
end
vim.cmd.TypstPreview()
local call = assert(calls[1])
local output = call.argv[4]
assert(vim.deep_equal(call.argv, { executable, "compile", uv.fs_realpath(typst), output }))
assert(call.cwd == vim.fs.dirname(uv.fs_realpath(typst)))
assert(output:match("%.pdf$") and vim.fs.dirname(output) ~= call.cwd)
assert(#opened == 0)
call.finish({ code = 1, stderr = "error: invalid Typst input" })
assert(vim.wait(1000, function()
    return messages[#messages]:find("invalid Typst input", 1, true) ~= nil
end))
assert(#opened == 0)

vim.cmd.TypstPreview()
local updated_output = calls[2].argv[4]
assert(updated_output ~= output)
calls[2].finish({ code = 0, stderr = "" })
assert(vim.wait(1000, function()
    return #opened == 1
end))
assert(opened[1] == updated_output)

vim.ui.open = function()
    return nil, "Visor sin asociación PDF"
end
vim.cmd.TypstPreview()
calls[3].finish({ code = 0, stderr = "" })
assert(vim.wait(1000, function()
    return messages[#messages]:find("Visor sin asociación PDF", 1, true) ~= nil
end))
assert(messages[#messages]:find(calls[3].argv[4], 1, true), "Keep the PDF path when the viewer fails")

vim.system = function()
    error("Typst bloqueado")
end
vim.cmd.TypstPreview()
assert(messages[#messages]:find("Typst bloqueado", 1, true))
vim.notify, vim.system, vim.ui.open, vim.fn.executable = notify, system, open, is_executable

vim.bo.filetype = "text"
assert(vim.fn.exists(":TypstPreview") == 0)
assert(vim.fn.maparg("<Space>tp", "n") == "")

edit("texto.txt", "texto plano", "text")
assert(not vim.wo.spell and not vim.wo.linebreak)
assert(vim.fn.exists(":TypstPreview") == 0)
vim.cmd.edit({ args = { markdown }, magic = { file = false, bar = false } })
check_prose()

edit("referencia.py", "answer = 42", "python")
edit("referencia.rs", "fn main() {}", "rust")
assert(package.loaded["configs.treesitter"] == nil, "File previews must not initialize the full language profile")
assert(vim.fn.maparg("<leader>tt", "n") == "")

print("Docs startup, editing and preview smoke passed")
