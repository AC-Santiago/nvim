-- Web smoke test for the HTML, CSS and TypeScript profiles.
-- Implements the web fixture, the native acceptance checks and the Linux parity
-- comparisons described in docs/designs/neovim-windows-web-rust.md.

local api = vim.api
local windows = vim.fn.has("win32") == 1

local root = assert(vim.uv.fs_mkdtemp(vim.fn.tempname() .. "-web-smoke-XXXXXX"))
local project = vim.fs.joinpath(root, "web fixture & project")

-- Fixture inputs: UTF-8 without BOM, LF separators and exactly one terminal LF.
local inputs = {
    ["package.json"] = '{"name":"neovim-web-fixture","version":"0.1.0","private":true,"type":"module"}\n',
    ["package-lock.json"] = '{"name":"neovim-web-fixture","version":"0.1.0","lockfileVersion":3,"packages":{"":{"name":"neovim-web-fixture","version":"0.1.0"}}}\n',
    ["tsconfig.json"] = '{"compilerOptions":{"module":"ESNext","moduleResolution":"Bundler","allowImportingTsExtensions":true,"noEmit":true,"strict":true},"include":["src/**/*.ts"]}\n',
    [".oxlintrc.json"] = '{"rules":{"no-unused-vars":"error"}}\n',
    ["index.html"] = '<div   class = "card">Hi</div>\n',
    ["styles.css"] = "main{color:red}\n",
    ["src/main.ts"] = 'import{greet}from "./message.ts";\nconsole.log(greet("Neovim"));\n',
    ["src/message.ts"] = "export function greet(name: string): string { return 'Hola, ' + name + '!'; }\n",
    ["src/lint.js"] = "const unused = 1;\nconsole.log('ready');\n",
}

-- Expected Prettier output for the fixture inputs.
local outputs = {
    ["index.html"] = '<div class="card">Hi</div>\n',
    ["styles.css"] = "main {\n  color: red;\n}\n",
    ["src/main.ts"] = "import { greet } from './message.ts';\nconsole.log(greet('Neovim'));\n",
}

-- Linux parity comparisons for the JavaScript and JSONC Prettier consumers.
local parity = {
    ["parity.js"] = {
        filetype = "javascript",
        input = "const value={a:1};\n",
        output = "const value = { a: 1 };\n",
    },
    ["parity.jsonc"] = {
        filetype = "jsonc",
        input = '// parity\n{"ok":true}\n',
        output = '// parity\n{ "ok": true }\n',
    },
}

local function write_bytes(path, content)
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    local handle = assert(io.open(path, "wb"))
    handle:write(content)
    handle:close()
    return path
end

local function read_bytes(path)
    local handle = assert(io.open(path, "rb"))
    local content = handle:read("*a")
    handle:close()
    return content
end

local function prepare_profile()
    assert(vim.fn.exists(":LanguageToolsInstall") == 2, "Load the modernized config in a disposable profile.")
    local languages = require("configs.languages")
    for _, name in ipairs({ "html", "css", "javascript" }) do
        assert(languages.is_enabled(name), "Enable the " .. name .. " profile before running the web smoke.")
    end
end

local function edit(file, filetype)
    vim.cmd.edit({ args = { file }, magic = { file = false, bar = false } })
    assert(vim.bo.filetype == filetype, "Expected " .. filetype .. " for " .. file)
    return api.nvim_get_current_buf()
end

local function client(buf, name)
    local server
    assert(
        vim.wait(20000, function()
            server = vim.lsp.get_clients({ bufnr = buf, name = name })[1]
            return server ~= nil and server.initialized
        end, 30),
        name .. " did not attach. Check the executable and :LspInfo."
    )
    return server
end

local function expect_root(server, expected_file)
    assert(
        vim.uv.fs_realpath(server.root_dir or "") == vim.uv.fs_realpath(vim.fs.dirname(expected_file)),
        ("Unexpected %s root: %s"):format(server.name, tostring(server.root_dir))
    )
end

local function expect_definition(buf, server, line, character, target, target_line)
    local params = {
        textDocument = { uri = vim.uri_from_bufnr(buf) },
        position = { line = line, character = character },
    }
    local found
    for _ = 1, 6 do
        local response = server:request_sync("textDocument/definition", params, 2500, buf)
        local result = response and response.result
        if result then
            local locations = vim.islist(result) and result or { result }
            for _, location in ipairs(locations) do
                local uri = location.targetUri or location.uri
                local range = location.range or location.targetSelectionRange or {}
                local start = range.start or {}
                if
                    uri
                    and start.line == target_line
                    and vim.uv.fs_realpath(vim.uri_to_fname(uri)) == vim.uv.fs_realpath(target)
                then
                    found = true
                end
            end
        end
        if found then
            break
        end
        vim.wait(200, function()
            return false
        end)
    end
    assert(found, ("%s did not resolve the definition in %s"):format(server.name, target))
end

local function expect_format(buf, wanted, content)
    local conform = require("conform")
    assert(
        vim.wait(15000, function()
            return vim.tbl_contains(
                vim.tbl_map(function(item)
                    return item.name
                end, conform.list_formatters(buf)),
                wanted
            )
        end, 30),
        "Missing formatter " .. wanted .. ". Check :ConformInfo and :LanguageToolsInstall."
    )

    local err
    assert(conform.format({ bufnr = buf, lsp_format = "never", timeout_ms = 15000 }, function(failure)
        err = failure
    end))
    assert(not err, tostring(err))

    api.nvim_buf_call(buf, function()
        vim.cmd.write({ mods = { noautocmd = true } })
    end)
    local filename = api.nvim_buf_get_name(buf)
    assert(read_bytes(filename) == content, wanted .. " produced unexpected bytes for " .. filename)
end

local function oxlint_diagnostics(buf)
    local namespace = require("lint").get_namespace("oxlint")
    return vim.diagnostic.get(buf, { namespace = namespace })
end

local function expect_oxlint()
    local lint = require("lint")
    assert(lint.linters.oxlint, "nvim-lint does not provide an oxlint definition.")

    local file = vim.fs.joinpath(project, "src/lint.js")
    local buf = edit(file, "javascript")
    vim.bo[buf].modified = true
    vim.cmd.write()
    assert(read_bytes(file) == inputs["src/lint.js"], "The saved JavaScript does not match the fixture")

    assert(
        vim.wait(20000, function()
            return vim.iter(oxlint_diagnostics(buf)):any(function(item)
                return item.code == "eslint(no-unused-vars)"
            end)
        end, 50),
        "Oxlint did not publish eslint(no-unused-vars)"
    )

    local finding = vim.iter(oxlint_diagnostics(buf)):find(function(item)
        return item.code == "eslint(no-unused-vars)"
    end)
    assert(finding.lnum == 0, ("Unexpected Oxlint line: %d"):format(finding.lnum))
    assert(finding.col == 6, ("Unexpected Oxlint column: %d"):format(finding.col))

    api.nvim_buf_set_lines(buf, 0, 1, false, {})
    vim.bo[buf].modified = true
    vim.cmd.write()
    assert(read_bytes(file) == "console.log('ready');\n", "The saved JavaScript does not match the fixture")

    assert(
        vim.wait(20000, function()
            return #oxlint_diagnostics(buf) == 0
        end, 50),
        "Oxlint did not clear its diagnostics"
    )
end

local function report_tools()
    local seen = {}
    local resolver = require("utils.language_tools")
    for _, tool in ipairs(require("utils.language_registry").inventory()) do
        if tool.enabled and resolver.windows_web[tool.id] and not seen[tool.id] then
            seen[tool.id] = true
            local path, reason, _, entry = resolver.command(tool, project)
            assert(path, reason)
            print(tool.id .. ": " .. path .. (entry and (" " .. entry) or ""))
            if tool.id == "oxlint" or tool.id == "prettier" then
                local argv = entry and { path, entry, "--version" } or { path, "--version" }
                local result = vim.system(argv, { text = true }):wait(5000)
                assert(result.code == 0 and result.stdout and result.stdout ~= "", tool.id .. " --version failed")
                print(tool.id .. " " .. vim.trim(result.stdout))
            end
        end
    end
end

local function smoke()
    prepare_profile()

    for relative, content in pairs(inputs) do
        local file = write_bytes(vim.fs.joinpath(project, relative), content)
        assert(read_bytes(file) == content, "Unexpected fixture bytes for " .. relative)
    end

    local marker = vim.fs.joinpath(project, "package.json")

    local html = edit(vim.fs.joinpath(project, "index.html"), "html")
    expect_root(client(html, "html"), marker)
    expect_format(html, "prettier", outputs["index.html"])

    local css = edit(vim.fs.joinpath(project, "styles.css"), "css")
    expect_root(client(css, "cssls"), marker)
    expect_format(css, "prettier", outputs["styles.css"])

    local ts = edit(vim.fs.joinpath(project, "src/main.ts"), "typescript")
    local vtsls = client(ts, "vtsls")
    expect_root(vtsls, marker)
    expect_definition(ts, vtsls, 1, 12, vim.fs.joinpath(project, "src/message.ts"), 0)
    expect_format(ts, "prettier", outputs["src/main.ts"])

    expect_oxlint()
    report_tools()

    if not windows then
        for relative, case in pairs(parity) do
            local file = write_bytes(vim.fs.joinpath(project, relative), case.input)
            local buf = edit(file, case.filetype)
            expect_format(buf, "prettier", case.output)
        end
    end
end

local ok, failure = xpcall(smoke, debug.traceback)
vim.fn.delete(root, "rf")
if not ok then
    vim.api.nvim_err_writeln(failure)
    vim.cmd.cquit(1)
else
    print("HTML, CSS, TypeScript, Prettier and Oxlint web smoke checks passed.")
    vim.cmd("qa!")
end
