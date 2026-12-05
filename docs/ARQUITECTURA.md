# Arquitectura de la configuración de Neovim

Este documento describe la configuración tal como está hoy. Reemplaza los contratos
`EGM.md` por carpeta que existían antes de la limpieza: la documentación histórica del
flujo de diseño vive en el historial de git, no en el árbol de trabajo.

- [README.md](../README.md) — instalación y uso.
- [KEYBINDINGS.md](../KEYBINDINGS.md) — atajos.
- [README_LANGUAGE_SYSTEM.md](./README_LANGUAGE_SYSTEM.md) — cómo habilitar o deshabilitar lenguajes.
- [MASON_CLEANUP_GUIDE.md](./MASON_CLEANUP_GUIDE.md) — limpieza manual de paquetes de Mason.

## Arranque

`init.lua` es el único punto de entrada y ejecuta, en este orden:

1. Define `vim.g.base46_cache` y `vim.g.mapleader = " "` **antes** de configurar lazy.nvim.
2. Garantiza lazy.nvim en `stdpath("data")/lazy/lazy.nvim`. Si falta, clona la rama
   `stable` en un directorio temporal contiguo y lo publica solo tras validar
   `lua/lazy/init.lua`. Si el destino existe incompleto, el arranque se detiene con un
   mensaje de recuperación en lugar de reinstalar encima.
3. `require("lazy").setup` con `configs.lazy`, importando `nvchad.plugins` (NvChad v2.5)
   y `plugins`. El callback de NvChad carga `options`.
4. Ejecuta `defaults` y `statusline` de la caché de Base46.
5. Ajusta las opciones de Neovide (opacidad, `refresh_rate`, `confirm_quit`, `scale_factor`).
6. Resuelve el intérprete de Python y lo publica en `vim.g.python3_host_prog`.
   `:PythonPath` muestra el valor elegido o informa que no hay intérprete.
7. Carga `nvchad.autocmds` y `autocmds`, e inicializa el seguimiento de estado de
   lenguajes con `require("utils.lang_loader").init_state_tracking()`.
8. Programa `require("mappings")` con `vim.schedule`.
9. Si `dms` está disponible, usa `dms cl copy` / `dms cl paste` como portapapeles y
   habilita `unnamedplus`.

### Resolución del intérprete de Python

`get_python_path()` evalúa en este orden y se detiene en la primera coincidencia ejecutable:

1. `$VIRTUAL_ENV` con el intérprete de la plataforma (`bin/python` o `Scripts/python.exe`).
2. Por cada nombre de entorno (`.venv`, `venv`, `.virtualenv`, en ese orden), recorre el
   directorio de trabajo **y todos sus padres** antes de pasar al siguiente nombre. Un
   `.venv` de un directorio padre tiene prioridad sobre un `venv` local.
3. `python3` y luego `python` en el `PATH`.

En Windows se desactiva la búsqueda en el directorio actual (`NoDefaultCurrentDirectoryInExePath`)
y se descarta el redireccionamiento de Microsoft Store que aparece antes de tener Python
instalado (se comprueba con `--version`).

## Estructura del repositorio

| Ruta | Responsabilidad |
| --- | --- |
| `init.lua` | Arranque descrito arriba. |
| `lua/options.lua`, `lua/mappings.lua`, `lua/autocmds.lua` | Opciones, atajos globales y autocomandos propios. |
| `lua/chadrc.lua` | Configuración de NvChad (tema `aquarium`, `tabufline`). Está en `.gitignore`: es local. |
| `lua/configs/` | Valores por defecto del editor: `lazy`, `languages`, `lsp`, `lint`, `conform`, `treesitter`, `oil-git`, `mason-dap`. |
| `lua/configs/DAP/` | Interfaz de depuración y perfiles por lenguaje. |
| `lua/plugins/` | Especificaciones de lazy.nvim. |
| `lua/plugins/lang/<lenguaje>/` | Paquetes por lenguaje: `init`, `lsp`, `lint`, `conform`, `treesitter`, `dap` y extras. |
| `lua/utils/` | Registro de lenguajes, resolución de ejecutables, instalación, LSP y limpieza de Mason. |
| `lsp/` | Definiciones nativas `vim.lsp.Config` por nombre de archivo. |
| `after/ftplugin/` | Ajustes por tipo de archivo (Markdown, Python, Rust, Typst). |
| `lua/themes/` | Temas de Base46. |
| `tests/` | Especificaciones y smoke tests ejecutables con Neovim headless. |

## Sistema de lenguajes

El diseño es declarativo: `lua/configs/languages.lua` es la única fuente de verdad y el
resto de adaptadores la consultan.

### Declaración

- Un booleano por perfil habilita o deshabilita el lenguaje. `is_enabled` exige el valor
  literal `true`; `get_config` devuelve una tabla vacía para perfiles desconocidos.
- El perfil `base` (Lua) siempre está activo: `lua_ls`, `stylua` y `luacheck`
  (este último solo fuera de Windows).
- Cada perfil declara `filetypes` y las listas `lsp`, `format` y `lint`. Cada
  herramienta usa `id`, `package` (paquete de Mason), `bin` (comando en el PATH),
  `options` y, opcionalmente, `filetypes` propios, `owner` e `install = false`.
- `windows_web_entries` permite declarar una entrada Node externa por `id` para las
  herramientas web de Windows.

### Inventario y adaptadores

| Módulo | Responsabilidad |
| --- | --- |
| `utils/language_registry.lua` | `inventory()` normaliza las declaraciones en registros por rol (LSP, formato, lint), incluidos los perfiles deshabilitados, con `id`, `package`, `bin`, `options`, `enabled`, `owner`, `install`, `node_entry` y `override_conflict`. |
| `utils/language_tools.lua` | `resolve`, `command`, `workspace` y `web_workspace`: resolución y validación de ejecutables. |
| `utils/language_lsp.lua` | `refresh()` combina los ajustes nativos con los del perfil, agrupa tipos de archivo por `id` y habilita los servidores que gestiona Neovim. |
| `utils/language_install.lua` | `run()` instala los paquetes elegibles que faltan, vuelve a comprobarlos en la raíz capturada y entrega el resultado a `:LanguageToolsInstall`. |
| `utils/lang_loader.lua` | `refresh_tools()` actualiza los adaptadores ya cargados; expone `init_state_tracking()`, `get_state_info()`, `manual_cleanup()`, `update_language_state()` y `get_install_list("dap_adapters")`. |
| `utils/mason_cleanup.lua` | Lee y escribe la línea base, protege paquetes y ejecuta la desinstalación confirmada. |

Los adaptadores de `lua/configs/lsp.lua`, `lua/configs/lint.lua` y
`lua/configs/conform.lua` leen el inventario; no mantienen listas paralelas.

### Resolución de ejecutables

Reglas de `language_tools`:

- Un `executable` declarado con ruta absoluta tiene prioridad. Sin él se usa `bin` o,
  en su defecto, el comando estático de la integración nativa (`vim.lsp.config`,
  `conform.formatters`, `lint.linters`).
- Se toma la primera coincidencia efectiva del PATH. `command()` rechaza un ejecutable
  cuya ruta canónica caiga dentro del workspace, salvo que se declare como override
  absoluto.
- Los registros con `owner` (por ejemplo `rust_analyzer` con `rustaceanvim`) conservan
  su propia integración: `language_lsp` no los habilita.
- En Windows, un wrapper `.cmd` de Mason se resuelve a través del recibo del paquete.
  `typstyle` no admite ese camino: requiere el ejecutable x64 oficial como override
  absoluto.
- Las cinco herramientas web de Windows (`html`, `cssls`, `vtsls`, `prettier`,
  `oxlint`) siguen un contrato npm validado: recibo de Mason, enlace registrado,
  manifiesto y entrada Node. Se puede declarar una `node_entry` externa absoluta y
  legible fuera del workspace; si compiten dos overrides explícitos, el registro informa
  el conflicto. El proceso se lanza con el ejecutable Node y la entrada validada como
  argumentos separados.
- Solo el estado `missing` solicita un paquete; `external` se conserva en los avisos,
  incluido el caso de Node o npm ausentes.

### Aprovisionamiento y limpieza

- `:LanguageToolsInstall` (definido en `lua/plugins/mason.lua`) instala las herramientas
  faltantes de los perfiles activos, deduplicando por paquete de Mason, y al terminar
  actualiza los adaptadores cargados. Mason usa `PATH = "skip"`.
- DAP mantiene su aprovisionamiento separado (`lua/configs/mason-dap.lua`).
- El estado vive en `nvim_language_state.json` dentro del directorio de datos de Neovim.
  La limpieza preserva los paquetes de `base`, de los perfiles habilitados, de sus
  adaptadores DAP y de `protected_tools`; cada lista de candidatos exige confirmación
  explícita **Yes**, incluso con un solo paquete. El procedimiento completo está en
  [MASON_CLEANUP_GUIDE.md](./MASON_CLEANUP_GUIDE.md).

## LSP nativo

Cada archivo de `lsp/` devuelve una tabla `vim.lsp.Config` cuyo nombre coincide con el
archivo. El inicio del servidor depende de que la configuración esté registrada,
habilitada, sea aplicable al búfer y de que el ejecutable esté disponible.

| Configuración | Comando | Tipos de archivo y marcadores de raíz |
| --- | --- | --- |
| `copilot` | `node <datos>/lazy/copilot.lua/copilot/js/language-server.js --stdio` | Python, Lua, Rust, Markdown, TOML, JavaScript, TypeScript y variantes React, HTML, CSS, JSON, YAML y SQL. Raíz: `.git`, `.`. |
| `lua_ls` | `lua-language-server` | Lua. Raíz: configuración de Lua, lint, formato y Selene, más `.git`. |
| `markdown_oxide` | `markdown-oxide` | Markdown. Raíz: `.moxide.toml`, `.obsidian`, `.git`. |
| `pyrefly` | `pyrefly lsp` | Python. Raíz: archivos de proyecto de Pyrefly o Python, más `.git`. |
| `ruff` | `ruff server` | Python. Raíz: `pyproject.toml`, `ruff.toml`, `.ruff.toml`, `.git`. |
| `tinymist` | `tinymist` | Typst. Raíz: `typst.toml`, `.git`. |

`lua/configs/lsp.lua` registra `lua_ls` con los diagnósticos de Lua desactivados, habilita
`copilot` solo fuera de Windows, configura los diagnósticos globales y llama a
`language_lsp.refresh()`. `pyrefly` notifica el código de salida al terminar.

## DAP

`lua/configs/DAP/init.lua` inicializa `nvim-dap-virtual-text` y `dapui`, define cinco
signos `Dap*`, configura los paneles (izquierdo para ámbitos, puntos de interrupción,
pilas y expresiones; inferior para REPL y consola) y abre o cierra la interfaz con los
eventos `event_initialized`, `event_terminated` y `event_exited`.

Los perfiles se cargan por nombre: recorre `lua/configs/DAP/lang/*.lua` y ejecuta con
`loadfile` solo los scripts cuyo nombre esté habilitado en `configs.languages`.

- `python.lua` registra `dap-python` y el perfil `launch file`, resolviendo el intérprete
  del proyecto.
- `javascript.lua` registra los adaptadores `pwa-node`, `pwa-chrome` y `node-terminal`
  con perfiles de JavaScript, TypeScript, JSX, TSX, Vue y Svelte. Los perfiles se
  registran antes de comprobar `js-debug-adapter`; si falta el ejecutable se emite un
  aviso. Chrome se lanza con `--remote-debugging-port=9222`.

## Plugins

`lua/plugins/init.lua` importa siete paquetes de lenguaje (Python, Typst, Rust, CSS,
HTML, SQL y Markdown) y registra nvim-lint y la integración de Mason para DAP. El paquete
de JavaScript existe en disco y sus módulos se consumen desde `configs/lint.lua` y desde
el registro de lenguajes, pero no se importa como especificación de lazy.nvim.

| Área | Especificaciones |
| --- | --- |
| Herramientas | `mason.lua`, `conform.lua` (carga en `BufWritePre`), nvim-lint desde `init.lua`. |
| Servicios de lenguaje | `nvim-lspconfig.lua`, `nvim-treesitter.lua`, `lazydev.lua`. |
| Completación | `blink-cmp.lua` amplía la especificación de NvChad con fuentes de LSP, Copilot, ortografía, SQL y DAP. |
| Archivos y búsqueda | `neo-tree.lua`, `oil.lua`, `oil_git.lua`. |
| Git | `fugitive.lua`, `lazygit.lua`. |
| IA | `copilot.lua`, `copilot-chat.lua`, `sidekick.lua`. |
| Mensajes e imágenes | `noice.lua`, `notify.lua`, `tiny-inline-diagnostic_nvim.lua`, `nvim-ufo.lua`, `image-nvim.lua`, `img-clip.lua`. |

### Fuente ortográfica de Blink

La fuente `spell` solo se ofrece cuando la ventana tiene `vim.wo.spell`. Con Tree-sitter
disponible evalúa las capturas de la posición actual: `nospell` la desactiva de
inmediato, `spell` la habilita y, si no hay captura `spell`, se habilita dentro de
`comment` o `string`. Si Tree-sitter no está disponible o la consulta falla, la fuente
se admite.

### Diferencias en Windows

Fuera de Windows se cargan nvim-dap y su integración de Mason, el adaptador DAP de Python,
Sidekick, Copilot (completado y LSP), Image.nvim y la vista previa de Typst; además
`copilot-chat` compila `tiktoken` y las fuentes Blink de Copilot y DAP están activas.
En Windows el perfil `rust` y `luacheck` quedan deshabilitados, `typstyle` no se instala
automáticamente y Conform carga con `ft = "typst"`.

## Ajustes por tipo de archivo

Los cuatro scripts de `after/ftplugin/` llaman a `require("configs.treesitter").start()`,
que activa resaltado, plegado e indentación cuando hay parser disponible.

- **Markdown**: ortografía en español, `conceallevel = 2` y un autocomando `LspAttach` sin
  filtro de búfer que desactiva definición y referencias del cliente `obsidian-ls`. Al no
  tener filtro, puede afectar a otros búferes que compartan ese cliente.
- **Typst**: ortografía en español.
- **Python**: solo Tree-sitter.
- **Rust**: atajos locales de búfer sobre `:RustLsp` (documentación, acciones de código,
  ejecutables, diagnósticos, Cargo, módulo padre, expansión de macros y unión de líneas),
  `gd` y `gD` para navegación LSP y `<leader>tt` para la lista de pruebas. Requieren que
  el comando `:RustLsp` esté disponible.

## Temas

`lua/themes/` define tres temas de Base46 (`green-dusk`, `green-dusk-improved` y
`toby-theme`). Cada módulo devuelve una tabla con `base_30`, `base_16`, `polish_hl` y
`type = "dark"`, y llama a `base46.override_theme` antes de devolverla. `<leader>th` abre
el selector de NvChad.

## Verificación

Comprobar la sintaxis de todo el Lua del repositorio sin cargar la configuración:

```bash
NVIM_LOG_FILE=/dev/null nvim --headless -u NONE -i NONE -l <(
  git ls-files --cached --others --exclude-standard -z -- '*.lua' |
    xargs -0 -r printf 'assert(loadfile("%s"))\n'
)
```

Ejecutar las pruebas de las utilidades de lenguaje:

```bash
nvim --headless -u NONE -i NONE -l tests/language_tools_spec.lua
nvim --headless -u NONE -i NONE -l tests/language_lsp_spec.lua
nvim --headless -u NONE -i NONE -l tests/language_install_spec.lua
nvim --headless -u NONE -i NONE -l tests/language_lint_spec.lua
nvim --headless -u NONE -i NONE -l tests/language_settings_spec.lua
nvim --headless -u NONE -i NONE -l tests/mason_cleanup_spec.lua
nvim --headless -u NONE -i NONE -l tests/conform_spec.lua
```

`tests/language_lint_spec.lua` necesita nvim-lint en el `runtimepath` y
`tests/conform_spec.lua` la variable `CONFORM_RTP` apuntando al checkout de Conform:

```bash
nvim --headless -u NONE -i NONE \
  --cmd "set rtp+=$HOME/.local/share/nvim/lazy/nvim-lint" -l tests/language_lint_spec.lua
CONFORM_RTP="$HOME/.local/share/nvim/lazy/conform.nvim" \
  nvim --headless -u NONE -i NONE -l tests/conform_spec.lua
```

`tests/neovim_language_smoke.lua` y `tests/neovim_web_smoke.lua` son comprobaciones de
humo que requieren un perfil de Neovim con las herramientas instaladas.
