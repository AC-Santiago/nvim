-- Contraste sobre bg: la sintaxis cumple WCAG AAA (7:1); muted es decorativo.
return {
    palette = {
        bg = "#0A1018",
        bg_alt = "#111A25",
        bg_line = "#17222F",
        bg_visual = "#1F3042",
        bg_float = "#263A4F",

        muted = "#5E7A94",
        fg_dim = "#8FAAC0",
        fg_soft = "#B3C9DA",
        fg = "#D7E6F2",
        fg_bright = "#EEF6FC",

        comment = "#8FB07A",
        keyword = "#F2B33D",
        func = "#5CC8F2",
        special = "#B9A6F7",
        string = "#C6DB8C",
        constant = "#F0A57E",

        ok = "#8FD46A",
        warn = "#FFC861",
        error = "#FF8C8C",
    },
    art = {
        colors = {
            k = "#1A2113", -- contorno
            d = "#3E5230", -- armadura
            g = "#5F7D41",
            G = "#86A656",
            s = "#8A938C", -- metal
            S = "#4A514C",
            r = "#A85A12", -- visor
            o = "#E9A126",
            y = "#FFD968",
        },
        sprite = {
            "........kkkkkkkkkk........",
            "......kkGGGGkkGGGGkk......",
            ".....kGGGggGddGggGGGk.....",
            "....kGGggggGddGggggGGk....",
            "...kGGgggggGddGgggggGGk...",
            "...kGggggggGddGggggggGk...",
            "..kGgggggggGddGgggggggGk..",
            "..kGggggkkkkkkkkkkggggGk..",
            "..kggkkkddddddddddkkkggk..",
            ".kkgkdddkkkkkkkkkkdddkgkk.",
            ".kskkkkkryyyooooookkkkksk.",
            "kSskkrryyyyoooooooorrkksSk",
            "kSskroyyyyooooooooooorksSk",
            "kSskroyyyoooooooooooorksSk",
            "kSskroyoooooooooooooorksSk",
            "kSskkroooooooooooooorkksSk",
            ".kskkkrroooooooooorrkkksk.",
            ".kkggkkkrrrrrrrrrrkkkggkk.",
            "..kgGgdkkkkkkkkkkkkdgGgk..",
            "..kkgGgdksSssssSskdgGgkk..",
            "...kkggdkSkSkkSkSkdggkk...",
            "....kkgdksSssssSskdgkk....",
            "......kkdkkkkkkkkdkk......",
            "........kkkkkkkkkk........",
        },
        emblem = {
            ".gGGGGg.",
            "sooyyoos",
        },
    },
    title = {
        "██╗  ██╗  █████╗  ██╗       ██████╗ ",
        "██║  ██║ ██╔══██╗ ██║      ██╔═══██╗",
        "███████║ ███████║ ██║      ██║   ██║",
        "██╔══██║ ██╔══██║ ██║      ██║   ██║",
        "██║  ██║ ██║  ██║ ███████╗ ╚██████╔╝",
        "╚═╝  ╚═╝ ╚═╝  ╚═╝ ╚══════╝  ╚═════╝ ",
    },
    lsp_icon = "\u{f06a9}",
    -- El escudo de energía se carga mientras avanzas por el archivo.
    track = { start = "\u{f0498} ", before = "▄", at = "▄", after = "▄", group = "Function" },
}
