-- Contraste sobre bg: la sintaxis cumple WCAG AAA (7:1); muted es decorativo.
return {
    palette = {
        bg = "#0A110A",
        bg_alt = "#131A12",
        bg_line = "#1A221A",
        bg_visual = "#222A21",
        bg_float = "#2D362C",

        muted = "#657A55",
        fg_dim = "#8FAD7A",
        fg_soft = "#B5CC9F",
        fg = "#D4E8C2",
        fg_bright = "#E8F5D8",

        comment = "#8BC47A",
        keyword = "#A8D66B",
        func = "#7DD4A3",
        special = "#9ADABB",
        string = "#F0E080",
        constant = "#DFC08A",

        ok = "#A3D97A",
        warn = "#E8B07A",
        error = "#F07A8A",
    },
    art = {
        -- Los tonos del pelaje salen de la foto de Toby.
        colors = {
            k = "#24140D", -- contorno, ojos y nariz
            d = "#53392D", -- orejas
            b = "#8A6244", -- pelaje
            t = "#DDC39A", -- canela
            w = "#FFFFFF",
            p = "#E88A8A", -- lengua
            P = "#C96A6E",
            v = "#9CC346", -- collar
            y = "#F2C94C", -- placa
            Y = "#C99A2E",
        },
        sprite = {
            "......kkkkkkkkkkkkkk......",
            "....kkbbbbbbbbbbbbbbkk....",
            "..kkdkbbbbbbttbbbbbbkdkk..",
            ".kdddkbbbbbbttbbbbbbkdddk.",
            ".kddddkbbbbbttbbbbbkddddk.",
            "kdddddkbbbbbttbbbbbkdddddk",
            "kddddkbttbbbttbbbttbkddddk",
            "kddddkbbbbbbttbbbbbbkddddk",
            "kdddkbbkwkbbttbbkwkbbkdddk",
            "kdddkbbkkkbttttbkkkbbkdddk",
            "kdddkbbkkkbttttbkkkbbkdddk",
            "kdddkbbbbbttttttbbbbbkdddk",
            "kdddkbbbttttkkttttbbbkdddk",
            "kdddkbbtttkkkkkktttbbkdddk",
            ".kddkbbtttkkkkkktttbbkddk.",
            ".kddkbbttttkkkkttttbbkddk.",
            "..kkkbbtttttkktttttbbkkk..",
            "....kbbtkttkkkkttktbbk....",
            ".....kbbtkkppppkktbbk.....",
            ".....kkbbtkppppktbbkk.....",
            "....kvkkkkkpPPpkkkkkvk....",
            "...kvvvvvvvkkkkvvvvvvvk...",
            "...kbvvvvvvvyyvvvvvvvbk...",
            "..kbbbbbbbbyYYybbbbbbbbk..",
        },
        emblem = {
            "ddbttbdd",
            "dbkttkbd",
        },
    },
    title = {
        "████████╗  ██████╗  ██████╗  ██╗   ██╗",
        "╚══██╔══╝ ██╔═══██╗ ██╔══██╗ ╚██╗ ██╔╝",
        "   ██║    ██║   ██║ ██████╔╝  ╚████╔╝ ",
        "   ██║    ██║   ██║ ██╔══██╗   ╚██╔╝  ",
        "   ██║    ╚██████╔╝ ██████╔╝    ██║   ",
        "   ╚═╝     ╚═════╝  ╚═════╝     ╚═╝   ",
    },
    lsp_icon = "\u{f03e9}",
    -- Toby camina hacia el hueso mientras avanzas por el archivo.
    track = { before = "·", at = "\u{f0a44}", after = "·", finish = " \u{f00b9}", group = "Constant" },
}
