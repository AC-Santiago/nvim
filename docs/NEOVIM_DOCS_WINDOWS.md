# Neovim Docs en Windows

## Requisitos

- Windows x64 y Neovim 0.12 o posterior. Si ya tienes Neovim, úsalo. Si hace falta, descarga el ZIP portátil `nvim-win64.zip`. [Descargas oficiales de Neovim](https://github.com/neovim/neovim/releases)
- El ZIP de `nvim-docs` trae el dashboard, Oil, la búsqueda, Blink y el diccionario de español. Puedes extraerlo en tu carpeta de usuario sin permisos de administrador. El arranque no descarga componentes.

## Instalar y abrir

1. Si descargaste Neovim, extrae el ZIP en `%LOCALAPPDATA%\Programs`. Comprueba que exista `%LOCALAPPDATA%\Programs\nvim-win64\bin\nvim.exe`.
2. Extrae el ZIP del perfil en `%LOCALAPPDATA%\nvim-docs`, con `init.lua` directamente dentro de esa carpeta. Si ya usabas una versión de este perfil, extrae el ZIP nuevo sobre ella.
3. Abre una ventana de PowerShell en tu carpeta de notas y ejecuta lo siguiente.

   ```powershell
   $env:NVIM_APPNAME = 'nvim-docs'
   & "$env:LOCALAPPDATA\Programs\nvim-win64\bin\nvim.exe"
   ```

   Si tu Neovim ya está en el PATH, usa `nvim` en la segunda línea. Abre el perfil habitual desde otra ventana de PowerShell.

## Escribir y buscar

Abre `notas.md` o `informe.typ` desde el dashboard. Blink sugiere palabras del documento y rutas al escribir. Pulsa `Ctrl+Espacio` para pedir sugerencias, `↑` o `↓` para elegir y `Enter` para aceptar.

| Acción | Tecla o comando |
| --- | --- |
| Guardar | `:write` |
| Siguiente falta y sugerencias ortográficas | `]s` y `z=` |
| Abrir la carpeta en Oil | `-` |
| Buscar archivos o texto en la carpeta de trabajo | `Espacio` → `ff` o `fw` |
| Buscar dentro del documento | `Espacio` → `fz` |
| Elegir un tema | `Espacio` → `th` |

## Opcional. LSP y vista previa

Copia únicamente los ejecutables que quieras usar en `%LOCALAPPDATA%\nvim-docs-data\bin`. Crea la carpeta `bin` si hace falta y vuelve a abrir el perfil.

| Para usar | Copia en `bin` |
| --- | --- |
| Sugerencias de enlaces y navegación en Markdown | `markdown-oxide.exe`. Usa el ejecutable de Windows x64 y renómbralo si el nombre incluye la versión. [Markdown Oxide](https://github.com/Feel-ix-343/markdown-oxide/releases/tag/v0.25.12) |
| Sugerencias de funciones y diagnósticos en Typst | `tinymist.exe`, extraído de `tinymist-x86_64-pc-windows-msvc.zip`. [Tinymist](https://github.com/Myriad-Dreamin/tinymist/releases/tag/v0.15.14) |
| Vista previa PDF en Typst | `typst.exe`, extraído del ZIP de Windows x64. Guarda el documento y pulsa `Espacio` → `tp`. [Typst](https://github.com/typst/typst/releases) |

Los servidores arrancan al abrir su tipo de documento. Para comprobarlos, usa `:checkhealth vim.lsp`. Si tu equipo usa rutas XDG personalizadas, consulta la carpeta de datos con `:echo stdpath('data')`. Un documento Typst con un paquete remoto `@preview/…` puede necesitar que ese paquete esté disponible en caché para trabajar sin conexión.
