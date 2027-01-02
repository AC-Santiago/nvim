---Plantillas del vault, con las mismas variables que entiende la app de ZenNotes.
---shortcut: no lee las claves de cabecera (`titleTemplate`, `targetFolder`…); añadirlas si alguna plantilla las usa.
local M = {}

-- La app admite los nombres de moment y los de date-fns, y copia tal cual lo que va entre corchetes.
local TOKENS = [=[\C\[[^]]*\]\|YYYY\|YY\|yyyy\|yy\|MMMM\|MMM\|MM\|M\|EEEE\|EEE\|dddd\|ddd\|dd\|d\|DD\|D\|ww\|w]=]
    .. [[\|HH\|mm\|ss]]
local CODES = {
    YYYY = "%Y",
    yyyy = "%Y",
    YY = "%y",
    yy = "%y",
    MMMM = "%B",
    MMM = "%b",
    MM = "%m",
    M = "%m",
    EEEE = "%A",
    dddd = "%A",
    EEE = "%a",
    ddd = "%a",
    DD = "%d",
    dd = "%d",
    D = "%d",
    d = "%d",
    ww = "%V",
    w = "%V",
    HH = "%H",
    mm = "%M",
    ss = "%S",
}

local function date(format, time)
    return vim.fn.substitute(format, TOKENS, function(match)
        local token = match[1]
        local text = CODES[token] and os.date(CODES[token], time) or token:sub(2, -2)
        return #token == 1 and text:gsub("^0", "") or text
    end, "g")
end

---@param body string Texto de la plantilla
---@param title string
---@param time integer
---@param content? string Va donde la plantilla deja el cursor; si no lo marca, al final
---@return string text, integer[] cursor Línea desde 1 y columna desde 0
function M.render(body, title, time, content)
    local values = {
        cursor = "\0",
        title = title,
        date = os.date("%Y-%m-%d", time),
        time = os.date("%H:%M", time),
        week = os.date("%V", time),
    }
    local text = body:gsub("{{%s*([^}]-)%s*}}", function(token)
        -- Una variable desconocida se queda como está, igual que en la app.
        return values[token] or vim.startswith(token, "date:") and date(token:sub(6), time) or nil
    end)
    local before, after = text:match("^(.-)%z(.*)$")
    before = (before or text) .. (content or "")
    local _, breaks = before:gsub("\n", "")
    return before .. (after or ""):gsub("%z", ""), { breaks + 1, #before:match("[^\n]*$") }
end

return M
