# Sistema Modular de Lenguajes para mi configuración de Neovim

## Descripción

Cada perfil declara los tipos de archivo y las herramientas que Neovim usa para LSP, formato y lint. Activa los perfiles que necesites y usa `:LanguageToolsInstall` para instalar sus herramientas faltantes.

## Archivos principales

- `lua/configs/languages.lua` contiene las opciones de activación y las declaraciones de `configs`. El perfil `base` siempre está activo.
- `lua/utils/language_registry.lua` reúne las declaraciones en un inventario que consultan Neovim LSP, Conform y nvim-lint. La activación considera los perfiles habilitados.

Cada perfil declara `filetypes` y las listas `lsp`, `format` y `lint` que necesita. Las herramientas se identifican por el `id` de su integración. Usa `package` para indicar el nombre del paquete en Mason u omítelo para una herramienta externa. `bin` indica el nombre del comando en el `PATH` y puede omitirse si la integración ya lo define de forma estática. `options` contiene los ajustes de la integración. Una herramienta con sus propios `filetypes` usa esa lista en lugar de la del perfil.

## Cómo usar

### Habilitar o deshabilitar un lenguaje

1. Edita `lua/configs/languages.lua` y cambia la opción del perfil. Por ejemplo, usa `python = false` para deshabilitar Python.
2. Reinicia Neovim para aplicar el cambio. Los paquetes instalados permanecen disponibles en disco.
3. Después de habilitar un perfil, ejecuta `:LanguageToolsInstall` desde el proyecto si te faltan herramientas.

El comando usa los ejecutables disponibles y solicita a Mason los paquetes faltantes de los perfiles activos. Varias entradas pueden compartir un paquete. Por ejemplo, el servidor, el linter y los formateadores de Ruff usan una sola instalación. Si el comando indica que una herramienta es externa, instálala con la distribución o el gestor de paquetes correspondiente. Para un fallo de Mason, consulta `:MasonLog`, corrige la causa y vuelve a ejecutar `:LanguageToolsInstall`.

### Web opcional en Windows

Desde PowerShell en Windows x64, comprueba `node --version` y `npm --version`. Activa `html = true`, `css = true` o `javascript = true` en `lua/configs/languages.lua`. El perfil `javascript` también cubre TypeScript. Reinicia, abre un archivo del proyecto y ejecuta `:LanguageToolsInstall`. Mason instala los servidores, Prettier y Oxlint que correspondan a los perfiles habilitados. Las herramientas Node ya instaladas necesitan Node para ejecutarse. npm se usa para instalar con Mason.

Si una herramienta de Mason necesita reparación, consulta `:MasonLog` y reinstala el paquete desde `:Mason`, o configura la entrada externa de esa herramienta. Instala el paquete npm en un directorio de confianza fuera de los proyectos y agrega una asignación antes de `return M` en `lua/configs/languages.lua`.

```lua
M.windows_web_entries.prettier = [[C:/Herramientas/Web/node_modules/prettier/bin/prettier.cjs]]
```

Usa como clave `html`, `cssls`, `vtsls`, `prettier` u `oxlint`. El valor es la ruta absoluta al archivo Node indicado en el campo `bin` del paquete. Una asignación de Prettier aplica a todos sus usos habilitados. Reinicia y usa `:LanguageToolsInstall` para revisar el estado. Las demás herramientas conservan su propia selección. Para volver a Mason, elimina la asignación, reinicia y ejecuta el comando otra vez. Si falta Node o npm, corrige el requisito y repite el comando.

Para verificar la integración sin un proyecto propio, prepara un perfil desechable con un `NVIM_APPNAME` único, activa los tres perfiles y aprovisiona las herramientas. Desde la raíz del repositorio ejecuta el smoke del proyecto web incorporado.

```powershell
nvim --headless -i NONE -n -c 'luafile tests/neovim_web_smoke.lua'
```

El smoke comprueba conexión de HTML, CSS y VTSLS, navegación en TypeScript, salida de Prettier y publicación y limpieza de diagnósticos de Oxlint. El [plan de verificación](designs/neovim-windows-web-rust.md#web-fixture-and-native-acceptance) detalla la prueba de instalación en la misma sesión y la recuperación con Prettier externo. Para paridad, ejecuta el mismo smoke en Linux con los perfiles habilitados y el mismo lockfile.

La aceptación en Windows 11 nativo comprobó la conexión de HTML en la misma sesión después de instalar con Mason y el smoke web con Prettier 3.10.1 y Oxlint 1.96.0. El usuario también confirmó la repetición con Prettier externo y el regreso a Mason. En Linux pasaron el smoke web y las siete pruebas focalizadas.

### Lua Language Server

El perfil `base` incluye Lua LS y StyLua. Desde un proyecto, ejecuta `:LanguageToolsInstall` si faltan, abre un archivo `.lua` y consulta `:LspInfo`. Usa `gd` sobre una referencia para comprobar la navegación. Lua LS busca primero la `.luarc.json` o `.luarc.jsonc` más cercana, después los marcadores de lint o formato y por último `.git`. En Linux, Luacheck se instala por separado y aporta diagnósticos de lint.

Si la raíz elegida abarca tu directorio de datos de Neovim y la ruta de Mason se rechaza como local al proyecto, abre Neovim desde el proyecto con una raíz propia. Para conservar esa raíz amplia, declara el `executable` absoluto de un Lua LS de confianza en `configs.base.lsp`.

### Agregar un linter a Python en Linux

Añade la entrada de Pylint a la lista `configs.python.lint` existente.

```lua
lint = {
    { id = "ruff", package = "ruff", bin = "ruff" },
    { id = "pylint", package = "pylint", bin = "pylint" },
},
```

Reinicia Neovim y ejecuta `:LanguageToolsInstall`. En Windows, Ruff sigue usando su lanzador nativo para Python.

### Agregar un lenguaje con herramientas existentes

Este ejemplo habilita Go con una declaración. Instala la distribución de Go y comprueba que `go` y `gofmt` estén en el `PATH` de Neovim. Añade el bloque a `lua/configs/languages.lua` antes de `return M`.

```lua
M.go = true
M.configs.go = {
    filetypes = { "go" },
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

Reinicia Neovim, ejecuta `:LanguageToolsInstall` y abre un archivo `.go`. `gopls` usa los marcadores de raíz de la declaración y ofrece sugerencias de tipos de variables. Puedes mostrar las sugerencias con `<leader>ih`. `gofmt` proviene de la distribución de Go y Conform lo usa al guardar. El ejemplo se verificó con gopls 0.24.0, que usa `assignVariableTypes`. [Opciones de gopls](https://go.dev/gopls/inlayHints)

## Ejecutables externos y Typstyle en Windows

El campo `executable` admite una ruta absoluta a un ejecutable de confianza y tiene prioridad sobre el `PATH`. Úsalo si la primera coincidencia en el `PATH` está dentro del proyecto o apunta a un ejecutable que necesitas reemplazar. Reinicia Neovim después de editar la declaración.

En Windows x64, descarga la versión oficial 0.15.2 de Typstyle y agrega su ruta absoluta a la entrada `configs.typst.format`. Mantén `install = not windows` para usar Mason en Linux y el ejecutable externo en Windows. [Archivos oficiales de Typstyle 0.15.2](https://github.com/typstyle-rs/typstyle/releases/expanded_assets/v0.15.2)

```lua
format = {
    {
        id = "typstyle",
        package = "typstyle",
        bin = "typstyle",
        install = not windows,
        executable = windows and "C:/Herramientas/Typstyle/typstyle-x86_64-pc-windows-msvc.exe" or nil,
    },
},
```

Después de reiniciar, ejecuta `:LanguageToolsInstall` para que Neovim compruebe `typstyle --version`. Abre un archivo `.typ` y consulta `:ConformInfo` para identificar el ejecutable que usa Conform. El acta recoge la aceptación general de Windows. Queda por registrar el SHA-256, la versión y el resultado individual de formato de Typstyle con el smoke. [Pasos para registrar el resultado](designs/neovim-modernization-linux-verification.md#ejecutar-la-aceptación-en-powershell) · [Cierre EGM](designs/neovim-modernization-linux-verification.md#cierre-egm)

## Depuración en Linux

Los perfiles de Linux declaran los paquetes de depuración en `dap_adapters`. Mason DAP gestiona su instalación por separado de `:LanguageToolsInstall`. En Python, `debugpy-adapter` inicia el adaptador y la configuración de lanzamiento elige el intérprete del proyecto, con `/usr/bin/python3` como alternativa. Usa los atajos de DAP para colocar un punto de interrupción e iniciar la sesión. [Atajos de depuración](../README.md#debugging-dap)

## SQL opcional en Linux

Mason instala `sql-language-server` 1.7.1. Con Node 24.20.0 y `vscode-languageserver-protocol` 3.18.6, el servidor sale con `ERR_PACKAGE_PATH_NOT_EXPORTED`. El formato sigue disponible mediante `sql-formatter`. [Proyecto del servidor SQL](https://github.com/joe-re/sql-language-server)

Para usar el LSP con esa versión, crea un directorio fuera de tus proyectos SQL, guarda allí este `package.json` y ejecuta `npm install` desde ese directorio.

```json
{
  "private": true,
  "dependencies": { "sql-language-server": "1.7.1" },
  "overrides": {
    "sql-language-server": { "vscode-languageserver-protocol": "3.17.5" }
  }
}
```

Agrega `executable` a la entrada `sqlls` de `configs.sql.lsp` con la ruta absoluta de `node_modules/.bin/sql-language-server` en ese directorio y reinicia Neovim. Esta combinación se verificó hasta la conexión del LSP en un búfer SQL. [Configuración de perfiles](../lua/configs/languages.lua)
