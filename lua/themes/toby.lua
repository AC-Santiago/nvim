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
    -- Dibujado a partir de sus fotos.
    art = {
        colors = {
            e = "#33251E", -- orejas
            r = "#80502F", -- puntas de las orejas
            C = "#B38550", -- coronilla
            c = "#96703F",
            b = "#684A34", -- cara
            m = "#3C2D27", -- hocico
            t = "#C79D66", -- cejas
            f = "#CDB286", -- melena
            h = "#8F6C47",
            k = "#120F12", -- nariz y pupilas
            n = "#5B5660",
            i = "#7A4522", -- iris
            w = "#FFFFFF",
            g = "#DAD4CA", -- barbilla
            p = "#DE8590", -- lengua
            P = "#B9616E",
            o = "#EC6A2C", -- pañoleta
            O = "#B4471B",
        },
        sprite = {
            "........cccccccccc........",
            "..e.ee.cccccccccccc.ee.e..",
            ".eeeeeeCCccccccccCCeeeeee.",
            ".eeeeeebCccccccccCbeeeeee.",
            "eeeeeeebccccccccccbeeeeeee",
            "reeeeebbbcccbbcccbbbeeeeer",
            "rreeeebbttbbbbbbttbbeeeerr",
            ".rreeebtttbbbbbbtttbeeerr.",
            ".rrefhtwkktbbbbtwkkthferr.",
            "..rfehtkiktbmmbtkikthefr..",
            "...fehbtttbmmmmbtttbhef...",
            "..ffehbbtbmmmmmmbtbbheff..",
            "..fhehbbmmmkkkkmmmbbhehf..",
            ".ffhehbmmmknkkkkmmmbhehff.",
            ".fhfhhbmmmkkkkkkmmmbhhfhf.",
            ".fhfhhbmmmmkkkkmmmmbhhfhf.",
            ".ffhfhbmmggmkkmggmmbhfhff.",
            "..fhfhbgkgggkkgggkgbhfhf..",
            "..ffhhbggkkkkkkkkggbhhff..",
            "...fhhhbgggppppgggbhhhf...",
            "...ffhhhbggpPPpggbhhhff...",
            "..oofffhhbbbbbbbbhhfffoo..",
            "..oooooofffhhhhfffoooooo..",
            "..fOooooooooooooooooooOf..",
        },
        emblem = {
            "erccccre",
            "fktmmtkf",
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
