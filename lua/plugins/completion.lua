local sql = require("configs.languages").is_enabled("sql")

local function allows_spelling()
    local buffer = vim.api.nvim_get_current_buf()
    if not vim.treesitter.highlighter.active[buffer] then
        return true
    end
    local row, column = unpack(vim.api.nvim_win_get_cursor(0))
    local found = {}
    for _, item in ipairs(vim.treesitter.get_captures_at_pos(buffer, row - 1, math.max(column - 1, 0))) do
        found[item.capture] = true
    end
    return not found.nospell and (found.spell or found.comment or found.string)
end

local function label_spelling(_, items)
    for _, item in ipairs(items) do
        item.labelDetails = {
            detail = item.preselect and " [Correcta]" or " [Sugerencia]",
            description = "Ortografía",
        }
        item.detail = "Corrección ortográfica"
    end
    return items
end

local function spelling_before_buffer(a, b)
    if a.source_id == "spell" and b.source_id == "spell" then
        return require("blink.cmp.fuzzy.sort").label(a, b)
    elseif a.source_id == "spell" and b.source_id == "buffer" then
        return true
    elseif a.source_id == "buffer" and b.source_id == "spell" then
        return false
    end
end

local function kind_icon(ctx)
    if ctx.source_id == "spell" then
        return ctx.item.preselect and "✓" or "📝"
    end
    return require("mini.icons").get("lsp", ctx.kind) .. ctx.icon_gap
end

local function source_name(ctx)
    return "[" .. ctx.source_name .. "]"
end

local function setup()
    local load = require("pack").load
    load("friendly-snippets")
    load("blink-cmp-spell")
    if sql then
        load("vim-dadbod")
        load("vim-dadbod-completion")
    end

    -- markview copia las fuentes de blink antes de este setup y perdería spell.
    for _, sources in pairs(require("blink.cmp.config").sources.per_filetype) do
        sources.inherit_defaults = true
    end
    require("blink.cmp").setup({
        keymap = {
            ["<CR>"] = { "accept", "fallback" },
            ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
            ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
            -- Lo encadena lua/mappings.lua con las sugerencias de Copilot.
            ["<C-y>"] = false,
        },
        fuzzy = {
            implementation = "prefer_rust",
            sorts = { spelling_before_buffer, "score", "kind", "label" },
        },
        sources = {
            -- spell y dadbod se desactivan solos sin 'spell' y fuera de SQL.
            default = { "lsp", "path", "snippets", "buffer", "spell", sql and "dadbod" or nil },
            per_filetype = { ["dap-repl"] = { "omni" }, dapui_watches = { "omni" } },
            providers = {
                snippets = { name = "Snippet" },
                omni = { name = "DAP" },
                spell = {
                    name = "Spell",
                    module = "blink-cmp-spell",
                    opts = { max_entries = 5, use_cmp_spell_sorting = true, enable_in_context = allows_spelling },
                    transform_items = label_spelling,
                },
                dadbod = sql and { name = "Dadbod", module = "vim_dadbod_completion.blink" } or nil,
            },
        },
        completion = {
            documentation = { auto_show = true, auto_show_delay_ms = 200, window = { max_width = 60 } },
            menu = {
                border = "single",
                draw = {
                    columns = {
                        { "kind_icon", "label", "label_description", gap = 1 },
                        { "kind", "source_name", gap = 1 },
                    },
                    components = {
                        kind_icon = { text = kind_icon },
                        kind = { width = { max = 10 } },
                        source_name = { text = source_name },
                    },
                },
            },
        },
    })
end

return {
    { "rafamadriz/friendly-snippets", lazy = true },
    { "ribru17/blink-cmp-spell", lazy = true },
    {
        "saghen/blink.cmp",
        version = vim.version.range("1"),
        config = function()
            vim.api.nvim_create_autocmd({ "InsertEnter", "CmdlineEnter" }, { once = true, callback = setup })
        end,
    },
}
