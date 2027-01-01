vim.opt.rtp:prepend(vim.fn.getcwd())
vim.opt.rtp:remove(vim.fs.joinpath(vim.fn.stdpath("data"), "site"))
local treesitter = require("configs.treesitter")
treesitter.setup()

local buffer = vim.api.nvim_get_current_buf()
vim.bo.indentexpr = "original()"
vim.bo.filetype = "text"
assert(vim.wo.foldmethod == "manual" and not vim.treesitter.highlighter.active[buffer])

vim.bo.filetype = "lua"
assert(vim.treesitter.highlighter.active[buffer], "any language with a parser is highlighted")
assert(vim.wo.foldmethod == "expr" and vim.wo.foldexpr == "v:lua.vim.treesitter.foldexpr()")
assert(vim.go.foldmethod == "manual", "folds belong to the window that shows the buffer")
assert(vim.bo.indentexpr == "original()", "the runtime indentation stays when there is no indents query")

vim.treesitter.query.set("lua", "indents", "(block) @indent.begin")
vim.bo.filetype = "lua"
assert(vim.bo.indentexpr == "v:lua.require'nvim-treesitter'.indentexpr()")

local queries = assert(vim.uv.fs_mkdtemp(vim.fn.tempname() .. "-queries-XXXXXX"))
vim.fn.mkdir(queries .. "/python")
for _, parser in ipairs({ "lua", "python", "typst" }) do
    vim.fn.mkdir(queries .. "/plugin/runtime/queries/" .. parser, "p")
end
vim.opt.rtp:append(queries .. "/plugin")
assert(vim.uv.fs_symlink(queries .. "/removed", queries .. "/typst"))
package.loaded["nvim-treesitter.config"] = {
    get_installed = function()
        return { "lua", "printf", "python", "typst" }
    end,
    get_install_dir = function()
        return queries
    end,
}
require("configs.languages").collect = function(field)
    assert(field == "parsers")
    return { "lua", "printf", "python", "rust", "typst" }
end
assert(
    vim.deep_equal(treesitter.missing(), { "lua", "rust", "typst" }),
    "a parser without its queries must be reinstalled"
)

local requested
package.loaded["utils.windows_parsers"] = {
    enabled = function()
        return true
    end,
    install = function(parsers)
        requested = parsers
    end,
}
treesitter.setup()
vim.api.nvim_exec_autocmds("UIEnter", {})
vim.wait(1000, function()
    return requested ~= nil
end, 10)
assert(vim.deep_equal(requested, { "lua", "rust", "typst" }), "Windows downloads missing parsers on startup")

vim.fn.delete(queries, "rf")
print("Tree-sitter highlighting, folds, indentation and missing parser checks passed.")
