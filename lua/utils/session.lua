---Una sesión nativa por carpeta de trabajo: ventanas, pestañas y archivos abiertos.
local M = {}

local function path()
    return vim.fs.joinpath(vim.fn.stdpath("state"), "sessions", vim.fn.sha256(vim.fn.getcwd()) .. ".vim")
end

function M.exists()
    return vim.uv.fs_stat(path()) ~= nil
end

---Abrir un archivo suelto (`nvim archivo`, un mensaje de commit) no reemplaza la sesión de la carpeta.
function M.save()
    local files = vim.iter(vim.fn.getbufinfo({ buflisted = 1 })):any(function(buffer)
        return buffer.name ~= "" and vim.bo[buffer.bufnr].buftype == ""
    end)
    if files and vim.fn.argc(-1) == 0 then
        vim.fn.mkdir(vim.fs.dirname(path()), "p")
        vim.cmd.mksession({ vim.fn.fnameescape(path()), bang = true })
    end
end

function M.restore()
    if M.exists() then
        vim.cmd.source(vim.fn.fnameescape(path()))
    else
        vim.notify("No hay una sesión guardada para esta carpeta.", vim.log.levels.WARN)
    end
end

return M
