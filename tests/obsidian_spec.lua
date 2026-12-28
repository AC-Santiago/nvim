vim.opt.rtp:prepend(vim.fn.getcwd())
vim.env.OBSIDIAN_VAULT_PATH = "~/vault"

local obsidian = require("configs.obsidian")
assert(obsidian.vault == vim.fs.normalize("~/vault"))
assert(not package.loaded.obsidian, "the plugin loads only in setup")

local options
package.loaded.obsidian = {
    setup = function(opts)
        options = opts
    end,
}
local attached = false
vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("obsidian_setup", {}),
    pattern = "markdown",
    callback = function()
        attached = true
    end,
})
vim.cmd("noautocmd setlocal filetype=markdown")
obsidian.setup()
assert(attached, "the buffer that loaded the plugin is attached")
assert(options.workspaces[1].path == obsidian.vault)

for title, slug in pairs({
    ["Mi primera nota"] = "-mi-primera-nota",
    ["¡Ánimo, Señor Núñez!"] = "-ánimo-señor-núñez",
    ["  --C++ / Rust 2 -- "] = "-c-rust-2",
    ["¿?"] = "",
}) do
    local id = options.note_id_func(title)
    assert(id:match("^%d+") == id:sub(1, 14) and id:sub(15) == slug, id)
end
assert(options.note_id_func(nil):match("^%d+$"))

local frontmatter = options.frontmatter.func
local created = frontmatter({ metadata = { id = "x", aliases = {}, tags = {} } })
assert(created.id == nil and created.aliases == nil)
assert(created.tipo == "permanente" and created.estado == "activo" and created.creado == created.actualizado)

local metadata = { aliases = { "a" }, tags = { "t" }, tipo = "fugaz", creado = "ayer", actualizado = "ayer", extra = 1 }
local updated = frontmatter({ metadata = metadata })
assert(updated.tipo == "fugaz" and updated.creado == "ayer" and updated.extra == 1)
assert(updated.actualizado ~= "ayer" and metadata.actualizado == "ayer")
assert(vim.deep_equal({ updated.aliases, updated.tags }, { { "a" }, { "t" } }))

print("obsidian configuration checks passed")
