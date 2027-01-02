# Neovim

Configuración personal de Neovim para Linux y Windows x64 nativo. Usa lo que Neovim ya trae (`vim.pack`, LSP, Tree-sitter, diagnósticos) y suma pocos plugins.

Está dedicada a Toby, el perro del autor, y a Halo. Los dos tienen su tema de colores y su dibujo en píxeles en el tablero de inicio y en la barra de estado. Este repositorio unifica también [nvim-Toby](https://github.com/AC-Santiago/nvim-Toby), que antes era una configuración aparte.

| Tema `toby` | Tema `halo` |
| --- | --- |
| ![Tablero de inicio con el tema Toby: Toby y el casco del Jefe Maestro en píxeles, el menú y los archivos recientes](docs/img/toby-tablero.png) | ![Tablero de inicio con el tema Halo: los mismos dibujos con el título en dorado y el fondo azul oscuro](docs/img/halo-tablero.png) |
| ![Código Python con autocompletado, documentación y Toby caminando hacia su hueso en la barra de estado](docs/img/toby-codigo.png) | ![Código Python con el explorador de archivos y el escudo de energía en la barra de estado](docs/img/halo-codigo.png) |

- [Atajos de teclado](KEYBINDINGS.md)
- [Lenguajes: activar, ajustar y agregar](docs/README_LANGUAGE_SYSTEM.md)
- [Arquitectura y pruebas](docs/ARQUITECTURA.md)
- [Limpieza de paquetes de Mason](docs/MASON_CLEANUP_GUIDE.md)

## Requisitos

- Neovim 0.12 o posterior.
- Git.
- ripgrep. En Windows, [se instala sin administrador](docs/README_LANGUAGE_SYSTEM.md#instalar-ripgrep-y-typst-en-windows-sin-administrador).
- En Linux, Tree-sitter CLI 0.26.1 o posterior, con `tar`, `curl` y un compilador de C. En Windows x64 no hace falta: los parsers [se descargan ya compilados](docs/README_LANGUAGE_SYSTEM.md#parsers-en-windows-sin-compilador).
- Una [Nerd Font](https://www.nerdfonts.com/).
- Python 3 con `venv`, para las herramientas de Python que instala Mason. En Debian y Ubuntu es el paquete `python3-venv`.

Opcionales:

- luacheck, para ver los diagnósticos de Lua. Mason no lo instala y no se usa en Windows.
- wl-clipboard o xclip, para compartir el portapapeles en Linux. [Por SSH no hacen falta](docs/ARQUITECTURA.md#portapapeles).
- lazygit, para abrirlo dentro del editor.
- Node.js y npm, para Copilot y las herramientas web.
- `gh`, para buscar issues y pull requests.
- `zn`, para las [notas de ZenNotes](#notas-de-zennotes).
- Una terminal con el protocolo gráfico de Kitty (kitty, Ghostty o WezTerm), para ver la foto y las imágenes.
- ImageMagick, para mostrar imágenes que no sean PNG.

## Instalación

En Linux:

```bash
git clone --branch main https://github.com/AC-Santiago/nvim.git ~/.config/nvim
nvim
```

En Windows, desde PowerShell:

```powershell
git clone --branch main https://github.com/AC-Santiago/nvim.git (Join-Path $env:LOCALAPPDATA 'nvim')
nvim
```

## Primer arranque

1. Abre `nvim`. `vim.pack` descarga los plugins que falten sin pedir confirmación. En Windows x64 también se descargan los parsers y un aviso indica cuándo terminan.
2. Ejecuta `:LanguageToolsInstall`. Instala los servidores, formateadores, linters, depuradores y parsers de los lenguajes activos. En Windows, [instala antes Typstyle](docs/README_LANGUAGE_SYSTEM.md#instalar-ripgrep-y-typst-en-windows-sin-administrador).
3. Para usar Copilot, abre un archivo de código, por ejemplo uno de Lua, y ejecuta `:LspCopilotSignIn`. El comando existe solo en búferes con Copilot conectado y no está disponible en Windows.
4. Ejecuta `:checkhealth configs`. Indica qué requisito o herramienta falta y para qué sirve.

Si un plugin falla o no se puede descargar, Neovim avisa y arranca con los demás. Los avisos anteriores se ven con `<leader>snh`.

Python, Rust, Typst y Markdown vienen activos; Rust solo fuera de Windows. Lua siempre lo está. HTML, CSS, JavaScript con TypeScript y SQL se activan en `lua/configs/languages.lua`.

En Windows no se cargan Copilot, la depuración, las imágenes ni la vista previa de Typst en el navegador. [Diferencias en Windows](docs/ARQUITECTURA.md#diferencias-en-windows)

### Temas

`toby` es el tema por defecto y `halo`, la alternativa. Se cambian con `<leader>th` y la elección se recuerda. Cada uno trae:

| | `toby` | `halo` |
| --- | --- | --- |
| Colores | Verdes de su cama y tonos de su pelaje | Azul del HUD, verde de la armadura y dorado del visor |
| Emblema en la barra | La cara de Toby | El casco del Jefe Maestro |
| Avance por el archivo | Toby camina hacia su hueso | El escudo de energía se carga |

Los dibujos usan bloques de texto con color real, así que funcionan en cualquier terminal moderna. Para ajustar un tema o agregar otro, [mira cómo está hecho](docs/ARQUITECTURA.md#temas).

### Foto en el tablero

Guarda una imagen PNG en `assets/toby.png`. Git la ignora, así que cada equipo usa la suya. Se muestra si la terminal admite el protocolo de Kitty y la ventana tiene al menos 124 columnas. En otro caso, y siempre en Windows y en Neovide, el tablero muestra los dibujos.

### Sesiones

Al salir se guardan las ventanas, las pestañas y los archivos abiertos de la carpeta. Para recuperarlos, abre `nvim` en esa carpeta y pulsa `s` en el tablero, o `<leader>qs` en cualquier momento. Abrir un archivo suelto con `nvim archivo` no cambia la sesión guardada.

### Formato al guardar

Los archivos se formatean al guardar. En Python también se quitan los imports sin usar. Para desactivarlo hasta cerrar Neovim, por ejemplo en un proyecto ajeno, pulsa `<leader>uf`. `<leader>fm` formatea cuando tú quieras.

### CLI de IA

`<leader>aa` abre dentro de Neovim una CLI de IA instalada, como Claude, Codex u OpenCode.

Para usar otra, pulsa `<leader>an`, escribe el comando que la abre, con sus argumentos, y ponle un nombre. Se abre al momento y queda en la lista de `<leader>aa` y `<leader>as`. Si el nombre es el de una CLI conocida, por ejemplo `claude`, tu comando reemplaza al suyo.

Los comandos se guardan en `ai_cli.json`, en la carpeta de datos de Neovim (`:echo stdpath("data")`), fuera del repositorio. Para quitar uno, bórralo de ese archivo y reinicia. No escribas claves en el comando: el archivo es texto sin cifrar.

`<leader>ah` envía un mensaje con la ruta del archivo, o de las líneas elegidas, a una IA que ya esté abierta en [herdr](https://herdr.dev) o herdr-core. Si herdr no reconoce el programa del panel, solo escribe el mensaje y tú pulsas Enter.

### Notas de ZenNotes

Los atajos que empiezan por `<leader>o` crean, buscan y enlazan notas de [ZenNotes](https://github.com/ZenNotes/zennotes), con las plantillas de la carpeta `templates` del vault. El vault puede ser una carpeta de este equipo o un servidor propio.

Necesitan `zn`, que se instala desde la app de ZenNotes, en Settings → CLI. `zn` guarda la lista de vaults y las claves. Para añadir uno:

```bash
zn vault add ~/ruta/a/tu/vault
zn connect https://tu-servidor
```

Si hay más de uno, Neovim pregunta la primera vez cuál usar y lo recuerda. `<leader>ov` lo cambia. Las notas del servidor se abren y se guardan como cualquier archivo, y la barra de estado las marca con una nube.

## Plugins

| Plugin | Para qué sirve |
| --- | --- |
| [snacks.nvim](https://github.com/folke/snacks.nvim) | Tablero, buscador, explorador, notificaciones, terminales, imágenes, guías de sangría y LazyGit |
| [mini.nvim](https://github.com/nvim-mini/mini.nvim) | Iconos y cierre automático de pares |
| [which-key.nvim](https://github.com/folke/which-key.nvim) | Ayuda de atajos |
| [blink.cmp](https://github.com/saghen/blink.cmp) | Autocompletado, con [friendly-snippets](https://github.com/rafamadriz/friendly-snippets) y [ortografía](https://github.com/ribru17/blink-cmp-spell) |
| [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig) | Definiciones de servidores LSP |
| [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) | Instalación de parsers, consultas y sangría |
| [mason.nvim](https://github.com/mason-org/mason.nvim) | Instalación de herramientas de lenguaje |
| [conform.nvim](https://github.com/stevearc/conform.nvim) | Formato al guardar |
| [nvim-lint](https://github.com/mfussenegger/nvim-lint) | Linters |
| [nvim-dap](https://github.com/mfussenegger/nvim-dap) | Depuración, con [nvim-dap-ui](https://github.com/rcarriga/nvim-dap-ui) y [valores en línea](https://github.com/theHamsta/nvim-dap-virtual-text) |
| [sidekick.nvim](https://github.com/folke/sidekick.nvim) | Ediciones sugeridas por Copilot y CLI de IA |
| [oil.nvim](https://github.com/stevearc/oil.nvim) | Editar carpetas como un búfer, con [estado de Git](https://github.com/benomahony/oil-git.nvim) |
| [gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim) | Cambios de Git en el margen |
| [img-clip.nvim](https://github.com/HakonHarnes/img-clip.nvim) | Pegar imágenes del portapapeles |

Estos se cargan solo con su lenguaje activo:

| Lenguaje | Plugins |
| --- | --- |
| Python | [uv.nvim](https://github.com/benomahony/uv.nvim) |
| Rust | [rustaceanvim](https://github.com/mrcjkb/rustaceanvim), [crates.nvim](https://github.com/saecki/crates.nvim) |
| Typst | [typst-preview.nvim](https://github.com/chomosuke/typst-preview.nvim) |
| Markdown | [markview.nvim](https://github.com/OXY2DEV/markview.nvim) |
| HTML | [live-preview.nvim](https://github.com/brianhuster/live-preview.nvim) |
| SQL | [vim-dadbod](https://github.com/tpope/vim-dadbod), [su interfaz](https://github.com/kristijanhusak/vim-dadbod-ui) y [su autocompletado](https://github.com/kristijanhusak/vim-dadbod-completion) |

### Actualizar plugins

```vim
:lua vim.pack.update()
```

Neovim abre un búfer con los cambios pendientes. Guárdalo con `:write` para aplicarlos o ciérralo con `:quit` para descartarlos. Después, reinicia.

`nvim-pack-lock.json` fija la revisión de cada plugin. Neovim lo reescribe al actualizar: inclúyelo en el commit y no lo edites a mano. Para volver a una versión anterior, recupera ese archivo con Git, reinicia y ejecuta lo siguiente.

```vim
:lua vim.pack.update(nil, { target = "lockfile" })
```

## Estructura

```text
├── init.lua               Punto de entrada
├── nvim-pack-lock.json    Revisiones de los plugins
├── lua/
│   ├── options.lua        Opciones del editor
│   ├── pack.lua           Carga de plugins sobre vim.pack
│   ├── mappings.lua       Atajos
│   ├── autocmds.lua       Autocomandos
│   ├── configs/           Lenguajes activos y ajustes de LSP, formato, lint y DAP
│   ├── langs/             Un archivo por lenguaje
│   ├── plugins/           Plugins generales, por área
│   ├── ui/                Tablero, barra de estado y pestañas
│   ├── themes/            Paleta, dibujos e iconos de cada tema
│   ├── profiles/          Perfil nvim-docs
│   └── utils/             Registro, instalación y limpieza de herramientas
├── colors/                Temas toby y halo
├── lsp/                   Definiciones propias de servidores
├── after/ftplugin/        Ajustes por tipo de archivo
├── assets/                Foto del tablero, ignorada por Git
├── spell/                 Diccionario de español
├── tests/                 Pruebas
└── docs/                  Documentación
```

## Perfil nvim-docs

Con `NVIM_APPNAME=nvim-docs`, la misma configuración arranca en un modo reducido para escribir Markdown y Typst sin conexión. Está pensado para equipos Windows con permisos limitados. [Guía del perfil](docs/NEOVIM_DOCS_WINDOWS.md)

## Ramas

- `main` es la versión estable, la que se instala.
- `develop` es la rama de integración.
- Cada cambio va en una rama corta que sale de `develop`, vuelve a ella y se borra al fusionarse. Cuando `develop` está lista, pasa a `main`.

## Licencia

[MIT](LICENSE)
