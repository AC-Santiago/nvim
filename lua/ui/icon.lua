---Icono y grupo de mini.icons. Sin el plugin devuelve un icono vacío: la barra se dibuja a cada momento.
return function(category, name)
    local ok, icons = pcall(require, "mini.icons")
    if ok then
        return icons.get(category, name)
    end
    return "", "Normal"
end
