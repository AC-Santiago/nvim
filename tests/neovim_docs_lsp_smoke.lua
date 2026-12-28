assert(vim.env.NVIM_APPNAME == "nvim-docs")
assert(package.loaded["blink.cmp"])
local api = vim.api
local uv = vim.uv
local root = assert(uv.fs_mkdtemp(vim.fn.tempname() .. "-notas LSP-XXXXXX"))

local function check_server(file, text, name, executable)
    local path = vim.fs.joinpath(root, file)
    assert(vim.fn.writefile({ text }, path) == 0)
    vim.cmd.edit({ args = { path }, magic = { file = false, bar = false } })
    local buf = api.nvim_get_current_buf()
    local client
    assert(
        vim.wait(8000, function()
            client = vim.lsp.get_clients({ bufnr = buf, name = name })[1]
            return client and client.initialized
        end),
        name .. " did not attach"
    )
    local extension = vim.fn.has("win32") == 1 and ".exe" or ""
    assert(client.config.cmd[1] == vim.fs.joinpath(vim.fn.stdpath("data"), "bin", executable .. extension))
    assert(client:supports_method("textDocument/completion"))
    assert(client.config.capabilities.textDocument.completion.completionItem.snippetSupport)
    return client, buf
end

assert(vim.fn.writefile({}, vim.fs.joinpath(root, ".moxide.toml")) == 0)
assert(vim.fn.writefile({ "# Nota vinculada" }, vim.fs.joinpath(root, "destino.md")) == 0)
check_server("nota.md", "[[destino]]", "markdown_oxide", "markdown-oxide")
local client, buf = check_server("nota.typ", "#tex", "tinymist", "tinymist")
local response = assert(client:request_sync("textDocument/completion", {
    textDocument = vim.lsp.util.make_text_document_params(buf),
    position = { line = 0, character = 4 },
}, 5000, buf))
assert(not response.err, vim.inspect(response.err))
local items = assert(response.result)
assert(
    vim.iter(items.items or items):any(function(item)
        return item.label == "text"
    end),
    "Tinymist did not return the text function"
)
print("Markdown Oxide and Tinymist LSP completion passed")
