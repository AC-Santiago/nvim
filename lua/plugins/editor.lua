return {
    {
        "stevearc/oil.nvim",
        config = function()
            require("oil").setup({ columns = { "icon", "permissions", "size", "mtime" } })
        end,
    },
    {
        "benomahony/oil-git.nvim",
        event = "FileType oil",
        config = function()
            require("oil-git").setup()
        end,
    },
    {
        "lewis6991/gitsigns.nvim",
        event = { "BufReadPost", "BufNewFile" },
        keys = {
            {
                "]h",
                function()
                    require("gitsigns").nav_hunk("next")
                end,
                desc = "Hunk siguiente",
            },
            {
                "[h",
                function()
                    require("gitsigns").nav_hunk("prev")
                end,
                desc = "Hunk anterior",
            },
        },
        config = function()
            require("gitsigns").setup({ signs = { delete = { text = "󰍵" }, changedelete = { text = "󱕖" } } })
        end,
    },
    {
        "HakonHarnes/img-clip.nvim",
        cmd = "PasteImage",
        keys = { { "<localleader>p", "<cmd>PasteImage<CR>", desc = "Pegar imagen del portapapeles" } },
        config = function()
            require("img-clip").setup({
                default = { prompt_for_file_name = false, drag_and_drop = { enabled = false } },
                filetypes = {
                    typst = {
                        template = [[
#figure(
  image("$FILE_PATH",),
  caption: [$CURSOR]
) <fig-$LABEL>
    ]],
                    },
                },
            })
        end,
    },
}
