vim.opt.rtp:prepend(vim.fn.getcwd())
vim.opt.rtp:remove(vim.fs.joinpath(vim.fn.stdpath("data"), "site"))
vim.env.SystemRoot = "C:/Windows"
vim.env.XDG_DATA_HOME = vim.fn.tempname()
local site = vim.fs.joinpath(vim.fn.stdpath("data"), "site")
vim.fn.mkdir(site, "p")
vim.opt.rtp:prepend(site)

local parsers = require("utils.windows_parsers")
assert(not parsers.enabled(), "other systems build their parsers")

local cli = 0
local has, executable = vim.fn.has, vim.fn.executable
vim.fn.has = function(feature)
    return feature == "win32" and 1 or has(feature)
end
vim.fn.executable = function(name)
    return name == "tree-sitter" and cli or executable(name)
end
jit.arch = "x64"
assert(parsers.enabled())
cli = 1
assert(not parsers.enabled(), "the CLI builds the revisions pinned by nvim-treesitter")
cli, jit.arch = 0, "arm64"
assert(not parsers.enabled(), "x64 libraries do not load on ARM")

for parser, package in pairs(parsers.packages) do
    assert(package[1]:match("^%d[%d.]*%-%d+$") and package[2]:match("^%x+$") and #package[2] == 64, parser)
end

local notices, commands, offline, blocked = {}, {}, true, false
vim.notify = function(message, level)
    notices[#notices + 1] = { text = message, level = level }
end
vim.treesitter.language.add = function(parser)
    return not blocked and vim.uv.fs_stat(site .. "/parser/" .. parser .. ".dll") ~= nil or nil, "DLL bloqueada"
end
local function write(path, text)
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    assert(vim.fn.writefile({ text }, path) == 0)
end
vim.system = function(command, _, done)
    commands[#commands + 1] = command
    if command[1] == "C:/Windows/System32/curl.exe" then
        if offline then
            done({ code = 6, stderr = "sin conexión\n" })
            return
        end
        write(command[#command - 1], command[#command]:match("/tree%-sitter%-(%l+)%-"))
    else
        assert(command[1] == "C:/Windows/System32/tar.exe" and command[5] == site)
        write(site .. "/" .. command[6], "")
        write(site .. "/" .. command[7] .. "/highlights.scm", "")
    end
    done({ code = 0, stderr = "" })
end
local function wait_notice(count)
    assert(vim.wait(2000, function()
        return #notices == count
    end, 10))
    return notices[count]
end

local restarted = {}
vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("LanguageTreesitter", {}),
    callback = function(event)
        restarted[#restarted + 1] = event.buf
    end,
})

assert(vim.deep_equal(parsers.install({ "lua", "python", "sql" }), { "sql" }), "lua ships with Neovim")
assert(#parsers.install({ "python" }) == 0 and #commands == 1, "a download in progress is not repeated")
local notice = wait_notice(2)
assert(notice.level == vim.log.levels.WARN and notice.text:find("python: sin conexión", 1, true))
assert(#commands == 1, "nothing is extracted without a download")

offline = false
parsers.install({ "python" })
notice = wait_notice(4)
assert(notice.level == vim.log.levels.WARN and notice.text:find("SHA-256", 1, true))
assert(#commands == 2 and not vim.uv.fs_stat(site .. "/parser/python.dll"), "an altered file is not extracted")

for _, parser in ipairs({ "python", "typst", "yaml" }) do
    parsers.packages[parser][2] = vim.fn.sha256(parser .. "\n")
end
restarted = {}
parsers.install({ "python", "typst" })
notice = wait_notice(6)
assert(notice.level == nil and vim.uv.fs_stat(site .. "/parser/typst.dll"), notice.text)
assert(vim.deep_equal(restarted, { vim.api.nvim_get_current_buf() }), "visible files start Tree-sitter")
assert(#parsers.install({ "python", "typst" }) == 0 and #notices == 6, "installed parsers are not downloaded again")

blocked = true
parsers.install({ "yaml" })
notice = wait_notice(8)
assert(notice.level == vim.log.levels.WARN and notice.text:find("yaml: DLL bloqueada", 1, true))

print("Prebuilt Windows parser checks passed.")
