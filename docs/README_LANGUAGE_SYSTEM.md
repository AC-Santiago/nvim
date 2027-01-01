# Sistema de lenguajes

Cada lenguaje es un archivo de `lua/langs/` que declara sus tipos de archivo, parsers, herramientas y plugins. `lua/configs/languages.lua` decide cuáles están activos. `:LanguageToolsInstall` instala lo que falte.

El funcionamiento interno está en [ARQUITECTURA.md](./ARQUITECTURA.md#sistema-de-lenguajes).

## Activar o desactivar un lenguaje

1. Edita `lua/configs/languages.lua` y cambia la opción del perfil. Por ejemplo, usa `python = false` para desactivar Python. El perfil `base`, con Lua, siempre está activo.
2. Reinicia Neovim. Los paquetes instalados permanecen en disco. [Cómo retirarlos](./MASON_CLEANUP_GUIDE.md)
3. Si activaste un perfil, ejecuta `:LanguageToolsInstall` desde el proyecto.

El comando usa los ejecutables disponibles y solicita a Mason los paquetes que falten. Varias entradas pueden compartir un paquete: el servidor, el linter y los formateadores de Ruff usan una sola instalación. También compila los parsers que falten, para lo que necesita el CLI de Tree-sitter. En Windows sin el CLI, [los descarga](#parsers-en-windows-sin-compilador).

Si indica que una herramienta es externa, instálala con la distribución o el gestor de paquetes correspondiente. Si falla un paquete de Mason, consulta `:MasonLog`, corrige la causa y repite el comando.

## Parsers en Windows sin compilador

En Windows x64, si no está el CLI de Tree-sitter, Neovim descarga al abrirse los parsers que falten, ya compilados, y avisa al terminar. No necesita administrador. `:LanguageToolsInstall` hace lo mismo y sirve para reintentar.

- Los archivos vienen de [rocks-binaries](https://github.com/lumen-oss/rocks-binaries), un proyecto ajeno a Neovim. La versión y el SHA-256 de cada uno están fijados en `lua/utils/windows_parsers.lua`; si no coinciden, no se instala.
- Si el aviso dice que un parser no se pudo cargar, instala [Microsoft Visual C++ Redistributable](https://learn.microsoft.com/es-es/cpp/windows/latest-supported-vc-redist) x64 o revisa si una política del equipo bloquea la DLL.
- Hay paquetes para Bash, Fish, LuaDoc, Ninja, printf, Python, reStructuredText, TOML, Typst y YAML. Los de Lua, Markdown y Vim ya vienen con Neovim. Los perfiles web y SQL siguen necesitando el CLI y [MSVC](#preparar-msvc-para-tree-sitter).
- Para renovar uno o pasar a compilarlos con el CLI, cierra Neovim y borra su DLL de `nvim-data\site\parser`.

Para agregar otro parser, anota en `M.packages` su versión y el SHA-256 del archivo `win32-x86_64.rock`. Comprueba antes que sus consultas no hereden de `ecma`, `jsx` o `html_tags`, que el paquete no incluye.

### Preparar MSVC para Tree-sitter

Solo hace falta para los parsers que no se descargan ya compilados.

`:TSInstall` ejecuta `tree-sitter build` y necesita `cl.exe`. Instala o modifica
**Build Tools for Visual Studio** y selecciona **Desarrollo para el escritorio con C++**,
con las herramientas MSVC x64/x86 y un SDK de Windows. Abre
**x64 Native Tools Command Prompt for VS** y ejecuta `powershell -NoLogo` desde ahí, para
que PowerShell herede las rutas del compilador, los encabezados y las bibliotecas del SDK.
Si usas `NVIM_APPNAME`, vuelve a definir en esa sesión el valor del perfil que pruebas.

Descarga el CLI de Tree-sitter para **Windows x64** y confirma qué ejecutable selecciona el
`PATH` antes de abrir Neovim:

```powershell
$treeSitter = (Get-Command tree-sitter.exe -ErrorAction Stop).Source
$treeSitter
dumpbin /headers $treeSitter | Select-String 'machine'
Get-Command cl.exe -ErrorAction Stop
```

Busca `8664 machine (x64)`. Si aparece `14C machine (x86)`, usa
`Get-Command tree-sitter.exe -All` para identificar la copia que está primera en el `PATH`
y dale prioridad a la versión x64. Abre Neovim desde esa PowerShell y comprueba que
`:echo executable('cl.exe')` devuelve `1`.

- Si Python o Typst se instalaron con el CLI x86 y Windows rechaza sus binarios, ejecuta
  `:TSUninstall python typst`, espera a que termine y reinstálalos con
  `:TSInstall python typst`. Los parsers de Lua y Markdown incluidos con Neovim siguen
  disponibles.
- Si el perfil rechaza las copias de `nvim-data/site/parser` (por ejemplo
  `markdown_inline.so`) y los parsers incluidos cargan con `--clean`, retira las copias
  con `:TSUninstall markdown markdown_inline` y reinicia. Si Lua da el mismo error,
  confirma su copia incluida y recupéralo con `:TSUninstall lua`.

## Formato de un perfil

El archivo devuelve una tabla. Todos los campos son opcionales salvo `filetypes`.

| Campo | Contenido |
| --- | --- |
| `filetypes` | Tipos de archivo del lenguaje. |
| `parsers` | Parsers de Tree-sitter que instala `:LanguageToolsInstall`. |
| `lsp`, `format`, `lint`, `dap` | Listas de herramientas. |
| `plugins` | Plugins que se cargan solo con el perfil activo. [Campos de un plugin](./ARQUITECTURA.md#carga-de-plugins) |

Cada herramienta admite estos campos:

| Campo | Contenido |
| --- | --- |
| `id` | Nombre en su integración: nvim-lspconfig, Conform o nvim-lint. En `dap` solo identifica la entrada. |
| `package` | Paquete de Mason. Sin él, la herramienta es externa. |
| `bin` | Comando en el `PATH`. Puede omitirse si la integración ya lo define como texto fijo. En `dap` es obligatorio. |
| `options` | Ajustes que se combinan con los de la integración. |
| `filetypes` | Sustituye a los del perfil para esa herramienta. |
| `executable` | Ruta absoluta que tiene prioridad sobre el `PATH`. |
| `install` | Con `false`, Mason no la instala. |
| `owner` | Plugin que gestiona el servidor en lugar de Neovim, como `rustaceanvim`. |

Los servidores se lanzan con un `cmd` en forma de lista. Si nvim-lspconfig lo define como función, declara la lista en `options.cmd`, como en `lua/langs/html.lua`.

## Agregar un lenguaje

Este ejemplo agrega Go. Instala la distribución de Go y comprueba que `go` y `gofmt` estén en el `PATH` de Neovim.

1. Crea `lua/langs/go.lua`.

   ```lua
   return {
       filetypes = { "go" },
       parsers = { "go" },
       lsp = {
           {
               id = "gopls",
               package = "gopls",
               options = {
                   root_markers = { "go.work", "go.mod", ".git" },
                   settings = { gopls = { hints = { assignVariableTypes = true } } },
               },
           },
       },
       format = { { id = "gofmt" } },
   }
   ```

2. Actívalo en `lua/configs/languages.lua`, junto a los demás. El nombre debe coincidir con el del archivo.

   ```lua
   go = true,
   ```

3. Reinicia Neovim, ejecuta `:LanguageToolsInstall` y abre un archivo `.go`.

`gopls` usa los marcadores de raíz de la declaración y ofrece sugerencias de tipos de variables, que se muestran con `<leader>ih`. `gofmt` proviene de la distribución de Go y Conform lo usa al guardar. El ajuste `assignVariableTypes` se verificó con gopls 0.24.0, antes de pasar a este formato de archivo. [Opciones de gopls](https://go.dev/gopls/inlayHints)

Para depurar, declara el adaptador en `dap` y configúralo en `lua/configs/dap/<nombre>.lua`. Ese archivo se carga solo cuando el perfil está activo. `lua/configs/dap/python.lua` sirve de ejemplo.

## Agregar un linter a Python en Linux

Añade Pylint a la lista `lint` de `lua/langs/python.lua`.

```lua
lint = {
    {
        id = "ruff",
        package = "ruff",
        bin = "ruff",
        options = { root_markers = { "pyproject.toml", "ruff.toml", ".ruff.toml" } },
    },
    { id = "pylint", package = "pylint", bin = "pylint" },
},
```

Reinicia Neovim y ejecuta `:LanguageToolsInstall`. En Windows solo se ejecutan Ruff y Oxlint, así que esta entrada no tiene efecto allí.

## Lua Language Server

El perfil `base` incluye Lua LS y StyLua. Desde un proyecto, ejecuta `:LanguageToolsInstall` si faltan, abre un archivo `.lua` y consulta `:checkhealth vim.lsp`. Usa `gd` sobre una referencia para comprobar la navegación. Lua LS busca primero su propia configuración, como `.luarc.json` o `.luarc.jsonc`, después los marcadores de lint o formato y por último `.git`. En Linux, Luacheck se instala por separado y aporta los diagnósticos.

Si la raíz elegida abarca tu directorio de datos de Neovim y la ruta de Mason se rechaza como local al proyecto, abre Neovim desde el proyecto con una raíz propia. Para conservar esa raíz amplia, declara el `executable` absoluto de un Lua LS de confianza en la entrada `lua_ls` de `lua/langs/base.lua`.

## Depuración en Linux

`:LanguageToolsInstall` instala también los adaptadores declarados en `dap`: `debugpy` para Python, `codelldb` para Rust y `js-debug-adapter` para JavaScript y TypeScript.

En Python, el programa se ejecuta con el [intérprete del proyecto](./ARQUITECTURA.md#resolución-del-intérprete-de-python). Si no se encuentra ninguno, debugpy usa el suyo, sin las dependencias de tu proyecto. [Atajos de depuración](../KEYBINDINGS.md#depuración)

## SQL opcional en Linux

Activa `sql = true` en `lua/configs/languages.lua`. El perfil incluye formato, LSP y la interfaz de bases de datos de Dadbod. [Atajos](../KEYBINDINGS.md#bases-de-datos)

El formato usa `sql-formatter` con el dialecto PostgreSQL y los ajustes de `.sqlformatterrc.json`. Se aplica a archivos `sql`, no a `mysql`.

El LSP necesita un paso más. Mason instala `sql-language-server` 1.7.1. Con Node 24.20.0 y `vscode-languageserver-protocol` 3.18.6, el servidor sale con `ERR_PACKAGE_PATH_NOT_EXPORTED`. [Proyecto del servidor SQL](https://github.com/joe-re/sql-language-server)

Para usarlo con esa versión, crea un directorio fuera de tus proyectos SQL, guarda allí este `package.json` y ejecuta `npm install` desde ese directorio.

```json
{
  "private": true,
  "dependencies": { "sql-language-server": "1.7.1" },
  "overrides": {
    "sql-language-server": { "vscode-languageserver-protocol": "3.17.5" }
  }
}
```

Después agrega la ruta absoluta del ejecutable en `lua/langs/sql.lua` y reinicia Neovim.

```lua
lsp = {
    {
        id = "sqlls",
        package = "sqlls",
        bin = "sql-language-server",
        executable = "/ruta/absoluta/node_modules/.bin/sql-language-server",
    },
},
```

Esta combinación se verificó hasta la conexión del LSP en un búfer SQL.

## Web opcional en Windows

Desde PowerShell en Windows x64, comprueba `node --version` y `npm --version`. Activa `html = true`, `css = true` o `javascript = true` en `lua/configs/languages.lua`. El perfil `javascript` también cubre TypeScript. Reinicia, abre un archivo del proyecto y ejecuta `:LanguageToolsInstall`. Mason instala los servidores, Prettier y Oxlint que correspondan a los perfiles activos. Node hace falta para ejecutar estas herramientas; npm, para instalarlas con Mason.

Si una herramienta de Mason necesita reparación, consulta `:MasonLog` y reinstala el paquete desde `:Mason`, o configura una entrada externa. Para lo segundo, instala el paquete npm en un directorio de confianza fuera de los proyectos y agrega una asignación antes de `return M` en `lua/configs/languages.lua`.

```lua
M.windows_web_entries.prettier = [[C:/Herramientas/Web/node_modules/prettier/bin/prettier.cjs]]
```

Usa como clave `html`, `cssls`, `vtsls`, `prettier` u `oxlint`. El valor es la ruta absoluta al archivo Node indicado en el campo `bin` del paquete. Una asignación de Prettier aplica a todos sus usos activos. Reinicia y usa `:LanguageToolsInstall` para revisar el estado. Las demás herramientas conservan su propia selección. Para volver a Mason, elimina la asignación, reinicia y repite el comando. Si falta Node o npm, instálalo y repite el comando.

Para verificar la integración sin un proyecto propio, prepara un perfil desechable con un `NVIM_APPNAME` único, activa los tres perfiles e instala las herramientas. Desde la raíz del repositorio, ejecuta el smoke del proyecto web incorporado.

```powershell
nvim --headless -i NONE -n -c 'luafile tests/neovim_web_smoke.lua'
```

El smoke comprueba la conexión de HTML, CSS y VTSLS, la navegación en TypeScript, la salida de Prettier y la publicación y limpieza de diagnósticos de Oxlint. Para comprobar la paridad, ejecuta el mismo smoke en Linux con los perfiles activos y el mismo lockfile.

La aceptación en Windows 11 nativo es anterior a la base actual. Cubrió la conexión de HTML en la misma sesión después de instalar con Mason, el smoke web con Prettier 3.10.1 y Oxlint 1.96.0, la repetición con Prettier externo y el regreso a Mason. Conviene repetirla en Windows con esta versión.

## Instalar ripgrep y Typst en Windows sin administrador

Pega esto en PowerShell. Descarga ripgrep, Typst y Typstyle en una carpeta de tu usuario y la agrega a tu `PATH`.

```powershell
$bin = "$env:LOCALAPPDATA\Programs\bin"
$tmp = "$env:TEMP\nvim-tools"
New-Item -ItemType Directory -Force $bin, $tmp | Out-Null

Invoke-WebRequest https://github.com/BurntSushi/ripgrep/releases/download/16.0.0/ripgrep-16.0.0-x86_64-pc-windows-msvc.zip -OutFile "$tmp\rg.zip"
Invoke-WebRequest https://github.com/typst/typst/releases/download/v0.15.1/typst-x86_64-pc-windows-msvc.zip -OutFile "$tmp\typst.zip"
Invoke-WebRequest https://github.com/typstyle-rs/typstyle/releases/download/v0.15.4/typstyle-x86_64-pc-windows-msvc.exe -OutFile "$bin\typstyle.exe"

'rg', 'typst' | ForEach-Object { Expand-Archive "$tmp\$_.zip" $tmp -Force }
Get-ChildItem $tmp -Recurse -Include rg.exe, typst.exe | Copy-Item -Destination $bin

$path = [Environment]::GetEnvironmentVariable('Path', 'User')
if ($path -notlike "*$bin*") { [Environment]::SetEnvironmentVariable('Path', "$path;$bin", 'User') }
```

Abre una terminal nueva y comprueba `rg --version`, `typst --version` y `typstyle --version`. Con `typstyle` en el `PATH` no hace falta configurar su ruta. Tinymist lo instala `:LanguageToolsInstall`, también en tu carpeta de usuario. Typst y Typstyle necesitan Microsoft Visual C++ Redistributable; ripgrep, no.

## Ejecutables externos y Typstyle en Windows

El campo `executable` admite una ruta absoluta a un ejecutable de confianza y tiene prioridad sobre el `PATH`. Úsalo si la primera coincidencia en el `PATH` está dentro del proyecto o apunta a un ejecutable que necesitas reemplazar. Reinicia Neovim después de editar la declaración.

En Windows, Typstyle no se instala con Mason. Basta con que el [ejecutable oficial x64](https://github.com/typstyle-rs/typstyle/releases) esté en el `PATH`, como lo deja [el paso anterior](#instalar-ripgrep-y-typst-en-windows-sin-administrador). Si lo tienes en otra carpeta, agrega su ruta absoluta en `lua/langs/typst.lua`.

```lua
format = {
    {
        id = "typstyle",
        package = "typstyle",
        bin = "typstyle",
        install = not windows,
        executable = windows and "C:/Herramientas/Typstyle/typstyle-x86_64-pc-windows-msvc.exe" or nil,
        options = { root_markers = { "typst.toml" } },
    },
},
```

Reinicia y ejecuta `:LanguageToolsInstall` para que Neovim compruebe `typstyle --version`. Abre un archivo `.typ` y consulta `:ConformInfo` para ver qué ejecutable usa Conform.

## Comprobar la configuración en Windows

1. Abre un archivo, guárdalo y abre una terminal con `<leader>h`. Comprueba `:PythonPath` con y sin un entorno virtual.
2. Espera el aviso de que los parsers están instalados, ejecuta `:LanguageToolsInstall` y después `:checkhealth configs`. Ante un fallo de Mason, consulta `:MasonLog` y repite el comando.
3. Desde la raíz del repositorio, ejecuta el smoke. El código `0` confirma los parsers, los LSP y el formato de Typst.

   ```powershell
   nvim --headless -i NONE -n -c "luafile tests/neovim_language_smoke.lua"
   $LASTEXITCODE
   ```

La última comprobación completa en un equipo con Windows 11 es del 23 de noviembre de 2026, anterior a la base actual.
