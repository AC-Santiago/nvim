# Arquitectura de la configuración de Neovim

Este documento describe la configuración tal como está hoy. Las decisiones de diseño
anteriores viven en el historial de git, no en el árbol de trabajo.

- [README.md](../README.md) — instalación, uso y lista de plugins.
- [KEYBINDINGS.md](../KEYBINDINGS.md) — atajos.
- [README_LANGUAGE_SYSTEM.md](./README_LANGUAGE_SYSTEM.md) — cómo activar, ajustar y agregar lenguajes.
- [MASON_CLEANUP_GUIDE.md](./MASON_CLEANUP_GUIDE.md) — limpieza manual de paquetes de Mason.

## Arranque

`init.lua` es el único punto de entrada y ejecuta, en este orden:

1. Si `NVIM_APPNAME` es `nvim-docs`, carga `lua/profiles/docs.lua` y termina. Ese perfil no
   usa nada de lo que sigue. [Guía del perfil](./NEOVIM_DOCS_WINDOWS.md)
2. Activa `vim.loader` y define `mapleader` (espacio) y `maplocalleader` (`\`).
3. `options`: opciones del editor, intérprete de Python, [portapapeles](#portapapeles) y ajustes de Neovide.
   También desactiva los proveedores de Node, Perl y Ruby y varios plugins incluidos, y
   antepone `mason/bin` al `PATH`.
4. `pack`: instala los plugins que falten, carga los de inicio y registra los diferidos.
5. `ui`: mensajes, tema, barra de estado y pestañas.
6. `autocmds`: vuelve al tablero al cerrar el último búfer, abre cada archivo en la última
   posición, guarda la [sesión](#sesiones) al salir y abre las
   [notas de un servidor de ZenNotes](#notas-de-zennotes).
7. `mappings`: atajos globales y los que se crean en `LspAttach`.

Los pasos 3 a 7 están aislados: si uno falla, se avisa y los demás arrancan igual, para poder
arreglarlo desde el propio Neovim.

### Portapapeles

La opción `clipboard` es `unnamedplus`: copiar y pegar usan el portapapeles del sistema.

- Si el comando `dms` está disponible, se usa `dms cl copy` / `dms cl paste`.
- En un Linux sin entorno gráfico ni tmux, como una sesión SSH, lo copiado se envía al terminal con
  OSC 52. Neovim no lo activa solo cuando `clipboard` tiene valor. `p` pega lo último copiado
  dentro de Neovim, porque muchos terminales no dejan leer su portapapeles; para pegar lo que
  copiaste fuera, usa el atajo de pegar del terminal.
- En los demás casos, Neovim elige la herramienta. `:checkhealth configs` indica cuál.

### Sesiones

`lua/utils/session.lua` guarda con `:mksession` una sesión por carpeta de trabajo en
`stdpath("state")/sessions`. Lo hace al salir si hay algún archivo abierto y Neovim se abrió sin
archivos como argumento. Las terminales y los paneles laterales no se guardan. Las notas de un
servidor de ZenNotes vuelven a la lista de búferes, pero no a su ventana.

### Carga de plugins

`lua/pack.lua` es un cargador mínimo sobre `vim.pack`. `setup()` reúne las especificaciones
de los lenguajes activos y las de cada archivo de `lua/plugins/`, en orden alfabético, y se
las pasa a `add()`. Un archivo nuevo en `lua/plugins/` se carga sin registrarlo en otro sitio.

`vim.pack` solo descarga: instala lo que falta sin pedir confirmación, y el momento de la
carga lo decide cada especificación.

| Campo | Efecto |
| --- | --- |
| `[1]` | Repositorio de GitHub, `"autor/nombre"`. |
| `version` | Rama, etiqueta o rango que se instala. |
| `cond` | Con `false`, el plugin se descarta: ni se instala ni se carga. |
| `event` | Carga en el primer `"Evento"` o `"Evento patrón"`. `"Later"` espera al primer dibujado. |
| `cmd` | Crea un comando provisional que carga el plugin y repite la llamada. |
| `keys` | Atajos `{ lhs, rhs, desc =, mode = }` que cargan el plugin al usarse. Si `rhs` es texto, su comando debe estar en `cmd`. |
| `lazy` | Con `true`, solo se carga como dependencia o con `load()`. |
| `deps` | Nombres de plugins que se cargan antes. |
| `config` | Función que se ejecuta después de cargar. |
| `build` | Función que se ejecuta tras instalar o actualizar. |

Sin `event`, `cmd`, `keys` ni `lazy`, el plugin se carga en el arranque.

Un plugin que falta o cuya configuración da un error produce un aviso y no impide cargar los
demás; un archivo de `lua/plugins/` con errores, tampoco. Si una descarga falla, `vim.pack` borra del
lockfile la revisión de ese plugin; `pack.lua` restaura el archivo para que el siguiente arranque
instale la revisión fijada y no la última.

`require` no carga plugins. Antes de usar los módulos de uno diferido hay que llamar a
`require("pack").load("nombre")`, como hace el atajo de formato con `conform.nvim`.

### Resolución del intérprete de Python

`require("utils.python").path()` se detiene en la primera coincidencia ejecutable:

1. `$VIRTUAL_ENV` con el intérprete de la plataforma (`bin/python` o `Scripts/python.exe`).
2. Por cada nombre de entorno (`.venv`, `venv`, `.virtualenv`, `env`, `.env`, en ese orden),
   recorre el directorio de trabajo **y todos sus padres** antes de pasar al siguiente nombre. Un
   `.venv` de un directorio padre tiene prioridad sobre un `venv` local.
3. `python3` y luego `python` en el `PATH`.

En Windows se desactiva la búsqueda en el directorio actual (`NoDefaultCurrentDirectoryInExePath`)
y se descarta el redireccionamiento de Microsoft Store que aparece antes de tener Python
instalado (se comprueba con `--version`).

`options.lua` publica el resultado en `vim.g.python3_host_prog` y `:PythonPath` lo muestra.
La depuración de Python usa la misma función.

## Estructura del repositorio

| Ruta | Responsabilidad |
| --- | --- |
| `init.lua` | Arranque descrito arriba. |
| `lua/options.lua`, `lua/mappings.lua`, `lua/autocmds.lua` | Opciones, atajos y autocomandos. |
| `lua/pack.lua`, `nvim-pack-lock.json` | Carga de plugins y revisiones fijadas. |
| `lua/plugins/` | Especificaciones de los plugins generales, por área. |
| `lua/langs/<lenguaje>.lua` | Todo lo de un lenguaje: tipos de archivo, parsers, herramientas y plugins. |
| `lua/configs/` | Lenguajes activos (`languages`), ajustes de `lsp`, `lint`, `conform`, `treesitter` y `rustaceanvim`, y `:checkhealth configs` (`health`). |
| `lua/configs/dap/` | Interfaz de depuración y adaptadores por lenguaje. |
| `lua/utils/` | Registro de lenguajes, resolución de ejecutables, instalación, LSP, intérprete de Python, limpieza de Mason, sesiones, CLI de IA y consola de Windows. |
| `lua/zennotes/` | [Notas de ZenNotes](#notas-de-zennotes), locales o de un servidor. |
| `lua/ui/` | Inicio de la interfaz, tablero, barra de estado y pestañas. |
| `colors/`, `lua/themes/` | Temas `toby` y `halo`: paleta, dibujos, iconos y grupos de resaltado. |
| `lua/profiles/` | Perfil `nvim-docs`. |
| `lsp/` | Definiciones nativas `vim.lsp.Config` de `markdown_oxide` y `tinymist`. |
| `after/ftplugin/` | Ajustes por tipo de archivo (Markdown, Rust, Typst y consola de depuración). |
| `assets/` | Foto opcional del tablero. Está en `.gitignore`: es local. |
| `tests/` | Especificaciones y smoke tests ejecutables con Neovim headless. |
| `.claude/skills/nvim-config/` | Instrucciones para que Claude Code trabaje en este repositorio y `check.sh`, que lo comprueba. |

## Sistema de lenguajes

El diseño es declarativo: cada archivo de `lua/langs/` describe un lenguaje y
`lua/configs/languages.lua` decide cuáles están activos. El resto de adaptadores los
consultan; no mantienen listas paralelas.

### Declaración

- `configs/languages.lua` carga todos los archivos de `lua/langs/`. Un booleano con el mismo
  nombre activa el perfil, y `is_enabled` exige el valor literal `true`.
- `base` (Lua) siempre está activo: `lua_ls`, `stylua` y, fuera de Windows, Copilot y
  `luacheck`.
- `active()` devuelve los perfiles activos, `collect(campo)` une un campo de todos ellos
  (por ejemplo `parsers`), `plugins()` devuelve sus plugins y `get_config(nombre)` devuelve
  una tabla vacía para perfiles desconocidos.
- `windows_web_entries` permite declarar una entrada Node externa por `id` para las
  herramientas web de Windows.

Los campos de cada perfil y de cada herramienta están en la
[guía de lenguajes](./README_LANGUAGE_SYSTEM.md#formato-de-un-perfil).

### Inventario y adaptadores

| Módulo | Responsabilidad |
| --- | --- |
| `utils/language_registry.lua` | `inventory()` normaliza las declaraciones en registros por rol (`lsp`, `format`, `lint` y, fuera de Windows, `dap`), incluidos los perfiles deshabilitados. Cada registro lleva `id`, `package`, `bin`, `executable`, `options`, `enabled`, `owner`, `install`, `node_entry` y `override_conflict`. |
| `utils/language_tools.lua` | `resolve`, `command`, `workspace` y `web_workspace`: resolución y validación de ejecutables. |
| `utils/language_lsp.lua` | `refresh()` combina los ajustes nativos con los del perfil, agrupa tipos de archivo por `id` y habilita los servidores que gestiona Neovim. |
| `utils/language_install.lua` | `run()` instala los paquetes elegibles que faltan y vuelve a comprobarlos en la raíz capturada. |
| `utils/language_command.lua` | Implementa `:LanguageToolsInstall`: instala, actualiza los adaptadores, compila o descarga los parsers que faltan y muestra el resultado. |
| `utils/windows_parsers.lua` | `install()` descarga en Windows x64 los parsers ya compilados; `packages` fija su versión y su SHA-256. |
| `utils/lang_loader.lua` | `refresh_tools()` actualiza los adaptadores ya cargados; expone `init_state_tracking()`, `get_state_info()`, `manual_cleanup()` y `update_language_state()`. |
| `utils/mason_cleanup.lua` | Lee y escribe la línea base, protege paquetes y ejecuta la desinstalación confirmada. |

`configs/lsp.lua`, `configs/lint.lua` y `configs/conform.lua` leen el inventario.
`configs/treesitter.lua` lee los `parsers` de los perfiles activos.

### Resolución de ejecutables

Reglas de `language_tools`:

- Un `executable` declarado con ruta absoluta tiene prioridad. Sin él se usa `bin` o,
  en su defecto, el comando estático de la integración nativa (`vim.lsp.config`,
  `conform.formatters`, `lint.linters`).
- Se toma la primera coincidencia efectiva del PATH. `command()` rechaza un ejecutable
  cuya ruta canónica caiga dentro del workspace, salvo que se declare como override
  absoluto. Fuera de Windows, los ejecutables del entorno virtual activo van al final: un
  `ruff` instalado en el proyecto no tapa al de Mason.
- Los registros con `owner` (por ejemplo `rust_analyzer` con `rustaceanvim`) conservan
  su propia integración: `language_lsp` no los habilita.
- En Windows, un wrapper `.cmd` de Mason se resuelve a través del recibo del paquete, que se
  consulta con `mason-registry`. `utils/mason_registry.lua` carga mason.nvim antes de usarlo.
  `typstyle` no admite ese camino: requiere el ejecutable x64 oficial, en el `PATH` o en
  `executable`.
- Las cinco herramientas web de Windows (`html`, `cssls`, `vtsls`, `prettier`,
  `oxlint`) siguen un contrato npm validado: recibo de Mason, enlace registrado,
  manifiesto y entrada Node. Se puede declarar una `node_entry` externa absoluta y
  legible fuera del workspace; si compiten dos overrides explícitos, el registro informa
  el conflicto. El proceso se lanza con el ejecutable Node y la entrada validada como
  argumentos separados.
- Solo el estado `missing` solicita un paquete; `external` se conserva en los avisos,
  incluido el caso de Node o npm ausentes.

### Aprovisionamiento y limpieza

- `:LanguageToolsInstall` (registrado en `lua/plugins/tools.lua`) instala las herramientas
  faltantes de los perfiles activos, adaptadores DAP incluidos, deduplicando por paquete de
  Mason. Al terminar actualiza los adaptadores cargados e instala los parsers que faltan o
  perdieron sus consultas. Sin el CLI de Tree-sitter, lo indica en el resultado; en Windows x64
  descarga los que tienen paquete.
- mason.nvim se carga con `:Mason`, `:MasonInstall`, `:MasonUpdate`,
  `:LanguageToolsInstall` o cuando `utils/mason_registry.lua` consulta el registro. Usa `PATH = "skip"` porque `options.lua` ya ajusta el `PATH`.
- El estado vive en `nvim_language_state.json` dentro del directorio de datos de Neovim y se
  crea al cargar mason.nvim. La limpieza preserva los paquetes de `base`, de los perfiles
  habilitados y de `protected_tools`; cada lista de candidatos exige confirmación explícita
  **Sí**, incluso con un solo paquete. El procedimiento completo está en
  [MASON_CLEANUP_GUIDE.md](./MASON_CLEANUP_GUIDE.md).

### Formato y lint

- Conform formatea al guardar con un límite de 500 ms. Si no hay formateador, usa el del LSP.
  `<leader>uf` cambia `vim.g.format_on_save`, que lo desactiva cuando vale `false`.
- nvim-lint se carga con los tipos de archivo que tienen linters activos y se ejecuta en
  `BufEnter`, `BufWritePost` e `InsertLeave`.
- En Windows, `utils/windows_lint.lua` lanza Ruff y Oxlint directamente, porque nvim-lint
  envuelve cada proceso en `cmd.exe`. Los demás linters no se ejecutan allí.

### Tree-sitter

`configs/treesitter.lua` activa el resaltado y los pliegues en cualquier tipo de archivo con
parser disponible, esté o no declarado en un perfil. La sangría de nvim-treesitter se usa
solo si el lenguaje tiene la consulta `indents`; si no, queda la del runtime. Los archivos se
abren con los pliegues desplegados.

En Windows x64 sin el CLI, `utils/windows_parsers.lua` descarga tras el primer dibujado los
parsers que faltan, ya compilados, con el `curl` y el `tar` de Windows. Comprueba su SHA-256,
los copia a `site/parser` y `site/queries` y activa Tree-sitter en los archivos a la vista. Un
fallo se avisa y se reintenta en el siguiente arranque.
[Paquetes y mantenimiento](./README_LANGUAGE_SYSTEM.md#parsers-en-windows-sin-compilador)

## LSP nativo

Las definiciones base vienen de nvim-lspconfig y los ajustes propios, del campo `options` de
cada herramienta en `lua/langs/`. Los dos archivos de `lsp/` permiten usar `markdown_oxide` y
`tinymist` en el perfil `nvim-docs`, que no carga nvim-lspconfig.

Un servidor arranca si su perfil está activo, su tipo de archivo coincide y su ejecutable
está disponible. `language_lsp` vuelve a validar el ejecutable contra la raíz del proyecto
antes de iniciarlo.

| Perfil | Configuración | Comando | Raíz |
| --- | --- | --- | --- |
| `base` | `lua_ls` | `lua-language-server` | Configuración de Lua LS; después lint, formato y Selene; por último `.git`. |
| `base` | `copilot` | `copilot-language-server --stdio` | `.git`. Se conecta a los tipos de archivo listados en `lua/langs/base.lua`. |
| `markdown` | `markdown_oxide` | `markdown-oxide` | `.moxide.toml`, `.obsidian`, `.git`. |
| `python` | `pyrefly` | `pyrefly lsp` | Archivos de proyecto de Pyrefly o Python, más `.git`. |
| `python` | `ruff` | `ruff server` | `pyproject.toml`, `ruff.toml`, `.ruff.toml`, `.git`. |
| `typst` | `tinymist` | `tinymist` | `typst.toml`, `.git`. |
| `rust` | `rust_analyzer` | Lo gestiona rustaceanvim. | La decide rustaceanvim. |
| `html` | `html` | `vscode-html-language-server --stdio` | `package.json`, `.git`. |
| `css` | `cssls` | `vscode-css-language-server --stdio` | `package.json`, `.git`. |
| `javascript` | `vtsls` | `vtsls --stdio` | Lockfile de npm, Yarn, pnpm o Bun; después `.git`. |
| `sql` | `sqlls` | `sql-language-server up --method stdio` | `.sqllsrc.json`. |

`lua/configs/lsp.lua` se carga al abrir el primer archivo. Configura los diagnósticos
(detalle bajo la línea actual con `virtual_lines`, sin subrayado y ordenados por gravedad),
desactiva los tokens semánticos en todos los servidores salvo `tinymist` y llama a
`language_lsp.refresh()`. Los diagnósticos de `lua_ls` están desactivados: los aporta
`luacheck`. Para ver el estado de los servidores usa `:checkhealth vim.lsp`.

## DAP

`lua/configs/dap/init.lua` define cinco signos `Dap*`, inicializa `nvim-dap-virtual-text` y
`dapui` con sus paneles por defecto, y abre o cierra la interfaz con los eventos
`event_initialized`, `event_terminated` y `event_exited`.

Después recorre los perfiles activos y carga `lua/configs/dap/<lenguaje>.lua` cuando existe:

- `python.lua` usa `debugpy-adapter` y el perfil `launch file`. Resuelve el intérprete del
  proyecto en cada lanzamiento. Las sesiones `attach` se conectan al host y puerto indicados.
  El adaptador responde también al nombre `debugpy`, el que usan los `launch.json` de VS Code.
- `javascript.lua` registra los adaptadores `pwa-node`, `pwa-chrome` y `node-terminal`, todos
  con `js-debug-adapter`, y perfiles de JavaScript, TypeScript, JSX, TSX, Vue y Svelte.
  Chrome se lanza con `--remote-debugging-port=9222`.

Ambos piden la ruta del adaptador a `utils/dap_command.lua`, que aplica las reglas de
[resolución de ejecutables](#resolución-de-ejecutables) y avisa si no se puede usar.

Rust no tiene archivo propio: rustaceanvim carga nvim-dap antes de iniciar y ofrece la
depuración con `codelldb`. Los adaptadores se instalan con `:LanguageToolsInstall`.

## Plugins

El [README](../README.md#plugins) explica para qué sirve cada uno. Esta tabla indica dónde se
declaran y cuándo se cargan.

| Archivo | Plugins | Carga |
| --- | --- | --- |
| `lua/plugins/ui.lua` | mini.nvim, snacks.nvim | Arranque. |
| `lua/plugins/ui.lua` | which-key.nvim | Tras el primer dibujado. |
| `lua/plugins/tools.lua` | nvim-treesitter | Arranque. |
| `lua/plugins/tools.lua` | nvim-lspconfig | Al abrir un archivo. |
| `lua/plugins/tools.lua` | conform.nvim | Al abrir un archivo, con cualquier `FileType` o con `:ConformInfo`. |
| `lua/plugins/tools.lua` | nvim-lint | Con los tipos de archivo que tienen linters. |
| `lua/plugins/tools.lua` | mason.nvim | Con sus comandos. |
| `lua/plugins/completion.lua` | blink.cmp | Arranque; se configura al entrar por primera vez en inserción o en la línea de comandos. |
| `lua/plugins/completion.lua` | friendly-snippets, blink-cmp-spell | Con blink.cmp. |
| `lua/plugins/editor.lua` | oil.nvim | Arranque. |
| `lua/plugins/editor.lua` | oil-git.nvim | Al abrir Oil. |
| `lua/plugins/editor.lua` | gitsigns.nvim | Al abrir un archivo. |
| `lua/plugins/editor.lua` | img-clip.nvim | Con `:PasteImage` o su atajo. |
| `lua/plugins/ai.lua` | sidekick.nvim | Al conectar un servidor LSP o con sus atajos. |
| `lua/plugins/dap.lua` | nvim-dap, nvim-dap-ui, nvim-dap-virtual-text, nvim-nio | Con los comandos o atajos de depuración. |
| `lua/langs/*.lua` | Los de cada lenguaje | Solo con el perfil activo, según su especificación. |

### Autocompletado

blink.cmp usa las fuentes LSP, rutas, snippets, búfer y ortografía. Con SQL activo suma
Dadbod, y en la consola de depuración usa las sugerencias de nvim-dap.

Copilot no es una fuente de Blink. Es un servidor LSP: su texto aparece con
`vim.lsp.inline_completion` y sus ediciones, con Sidekick. `<C-y>` prueba en orden la edición
sugerida, el texto de Copilot y la opción del menú. Esa cadena está en `lua/mappings.lua`.

### CLI de IA

- `lua/utils/ai_cli.lua` guarda las CLI propias en `stdpath("data")/ai_cli.json` y las registra
  en Sidekick. El comando se pasa entero a `sh -c`, o a `cmd.exe /s /c` en Windows, para que
  admita comillas, argumentos y alias de Microsoft Store.
- `lua/utils/herdr.lua` consulta los paneles con `herdr pane list` y `hc ls`. Con `herdr` solo
  pulsa Enter si reconoce la IA. `hc send` siempre lo pulsa, así que las consolas de herdr-core
  se omiten: el mensaje se ejecutaría como un comando.

### Notas de ZenNotes

`lua/zennotes/` no usa ningún plugin. Todo pasa por `zn --json`, el programa de terminal de
ZenNotes, que responde igual para una carpeta y para un servidor, y guarda él las claves.

- `cli.lua` ejecuta `zn`. Sabe a qué vault pertenece un búfer por el principio de su nombre: la
  carpeta del vault o `zennotes://servidor/`.
- `init.lua` tiene las acciones de los atajos. Crea cada nota en dos pasos, `zn create` y
  `zn write`, porque `zn create --body` pone el título delante del frontmatter y lo rompe.
- `template.lua` rellena las variables de las plantillas con las mismas reglas que la app.
- `remote.lua` abre y guarda las notas de un servidor con `BufReadCmd` y `BufWriteCmd`. Si la nota
  cambió en el servidor después de abrirla, no la guarda y avisa; `:write!` la reemplaza.
  markdown-oxide solo trabaja con archivos, así que en estas notas un servidor LSP escrito en Lua
  completa `[[` y resuelve `gd`.

Límites de `zn`: no sube imágenes, así que `<leader>op` avisa en las notas de un servidor, y no da
los ajustes del vault, así que las diarias van siempre a `daily/AAAA-MM-DD.md`.

Al renombrar una nota local, `zn` cambia también su título `#` si la app tiene activado `Sync title
heading on rename`. En las notas de un servidor no lo toca.

### Fuente ortográfica de Blink

La fuente `spell` solo ofrece sugerencias con la opción `spell` activa en la ventana. Con el
resaltado de Tree-sitter activo evalúa las capturas de la posición del cursor: `nospell` la
desactiva y `spell`, `comment` o `string` la habilitan. Sin ese resaltado, la fuente se
admite. Sus resultados aparecen antes que los del búfer.

### Diferencias en Windows

- No se cargan nvim-dap y sus complementos, el servidor de Copilot ni la vista previa de Typst
  en el navegador. Las imágenes de Snacks quedan desactivadas.
- Sidekick abre las CLI de IA, pero no sugiere ediciones, porque dependen de Copilot.
- El perfil `rust` está deshabilitado y `luacheck` no se declara. El diseño para activarlo, sin
  implementar y anterior a la base actual, está en git:
  `git show 4154891:docs/designs/neovim-windows-web-rust.md`.
- `typstyle` no se instala con Mason. Neovim comprueba el ejecutable externo con `--version`
  antes de usarlo.
- Solo se ejecutan los linters Ruff y Oxlint.
- Sin el CLI de Tree-sitter, los parsers se descargan ya compilados. [Tree-sitter](#tree-sitter)
- uv.nvim no activa el entorno `.venv` al abrir Python, porque escribiría un `PATH` inválido.
- Los atajos de terminal abren PowerShell 7, también la de Microsoft Store, o Windows PowerShell si
  no está. `:terminal` y `:!` siguen usando `cmd`.

## Ajustes por tipo de archivo

Los scripts de `after/ftplugin/` delegan en `lua/profiles/docs.lua` o terminan cuando el
perfil es `nvim-docs`. En el perfil completo:

- **Markdown**: ortografía en español y `conceallevel = 2`.
- **Typst**: ortografía en español.
- **Consola de depuración**: el menú de completado no inserta nada hasta que eliges.
- **Rust**: atajos de búfer sobre `:RustLsp`. [Lista de atajos](../KEYBINDINGS.md#rust)

Tree-sitter no necesita estos scripts: se activa para todos los tipos de archivo.

## Interfaz

`lua/ui/init.lua` prepara la interfaz después de cargar los plugins de inicio:

- **Mensajes**: activa `vim._core.ui2`, la interfaz experimental de Neovim para mensajes y
  línea de comandos. Si falla, queda la clásica.
- **Barra de estado** (`statusline.lua`): emblema del tema, modo, archivo, rama y cambios de
  Git, progreso y clientes LSP, diagnósticos, avance por el archivo (desde 100 columnas) y
  posición.
- **Pestañas** (`tabline.lua`): los búferes en el mismo orden que `:bnext`, seleccionables con
  el ratón, y las páginas de pestañas si hay más de una.
- **Tablero** (`dashboard.lua`): los dibujos de Toby y del Jefe Maestro, atajos, archivos
  recientes y la [foto opcional](../README.md#foto-en-el-tablero). Si no caben los dibujos,
  muestra solo el nombre del tema.

snacks.nvim aporta el buscador, el explorador, las notificaciones, las entradas de texto, las
guías de sangría, el resaltado de referencias y la columna de signos.

### Temas

El tema por defecto es `toby` y `halo` es el otro. Cada uno es un archivo de `lua/themes/`:

| Campo | Contenido |
| --- | --- |
| `palette` | Colores de la interfaz y la sintaxis. |
| `art` | `colors` asigna un color a cada letra; `sprite` es el dibujo del tablero y `emblem`, el de la barra. |
| `title` | Letras grandes del tablero. |
| `lsp_icon`, `track` | Icono de los servidores LSP y avance por el archivo en la barra de estado. |

`lua/themes/highlights.lua` convierte cualquier paleta en grupos de resaltado: solo los que
difieren de los enlaces por defecto de Neovim y de cada plugin. Para agregar un tema, crea su
archivo, regístralo en `lua/themes/init.lua` y añade `colors/<nombre>.lua`.

`lua/ui/pixel.lua` dibuja dos píxeles por celda con medios bloques: cada letra es un píxel y el
punto es transparente. Los dibujos necesitan un número par de filas. Con un tema ajeno, la
barra y el tablero usan los de Toby. El perfil `nvim-docs` usa el tema `toby`.

El selector de temas guarda la elección confirmada en `theme.txt`, dentro del directorio de
datos. Al arrancar se restaura; si el tema guardado no existe, se usa `toby`.

## Verificación

En Linux, `.claude/skills/nvim-config/scripts/check.sh` ejecuta formato, lint, las pruebas y los smoke de
lenguajes y de `nvim-docs`. Los comandos siguientes sirven para lanzar cada parte por separado.

Comprobar la sintaxis de todo el Lua del repositorio sin cargar la configuración:

```bash
NVIM_LOG_FILE=/dev/null nvim --headless -u NONE -i NONE -l <(
  git ls-files --cached --others --exclude-standard -z -- '*.lua' |
    xargs -0 -r printf 'assert(loadfile("%s"))\n'
)
```

Cada archivo `tests/*_spec.lua` se ejecuta por separado desde la raíz del repositorio. En Windows,
donde no hay `check.sh`, es la forma de lanzarlos:

```bash
nvim --headless -u NONE -i NONE -l tests/pack_spec.lua
```

Tres pruebas necesitan un plugin instalado. `language_lsp_spec` lo recibe en `LSPCONFIG_RTP`,
`conform_spec` en `CONFORM_RTP` y `language_lint_spec` en el `runtimepath`:

```bash
plugins="$HOME/.local/share/nvim/site/pack/core/opt"
LSPCONFIG_RTP="$plugins/nvim-lspconfig" \
  nvim --headless -u NONE -i NONE -l tests/language_lsp_spec.lua
CONFORM_RTP="$plugins/conform.nvim" \
  nvim --headless -u NONE -i NONE -l tests/conform_spec.lua
nvim --headless -u NONE -i NONE \
  --cmd "set rtp+=$plugins/nvim-lint" -l tests/language_lint_spec.lua
```

`mappings_spec` carga la configuración completa y comprueba que `KEYBINDINGS.md` coincida con
los atajos reales. Se ejecuta desde el directorio de configuración, con los plugins instalados:

```bash
cd ~/.config/nvim && nvim --headless -u NONE -i NONE -l tests/mappings_spec.lua
```

Los smoke tests usan herramientas reales:

| Prueba | Necesita |
| --- | --- |
| `tests/neovim_language_smoke.lua` | Un perfil con los parsers y las herramientas de Markdown, Python, Typst y Lua. |
| `tests/neovim_web_smoke.lua` | Lo anterior con `html`, `css` y `javascript` activos. |
| `tests/neovim_docs_smoke.lua` | `NVIM_APPNAME=nvim-docs` y un perfil limpio, sin el ejecutable de Typst. |
| `tests/neovim_docs_ui_smoke.lua` | `NVIM_APPNAME=nvim-docs`, los plugins del ZIP portátil y ripgrep, sin servidores LSP. |
| `tests/neovim_docs_lsp_smoke.lua` | `NVIM_APPNAME=nvim-docs`, los plugins del ZIP portátil y los ejecutables de Markdown Oxide y Tinymist en la carpeta `bin` del directorio de datos. |

```bash
nvim --headless -i NONE -n -c 'luafile tests/neovim_language_smoke.lua'
NVIM_APPNAME=nvim-docs \
  nvim --headless -u init.lua -i NONE -n -l tests/neovim_docs_smoke.lua
```
