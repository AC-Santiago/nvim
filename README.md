# Neovim

Configuración personal de Neovim para Linux y Windows x64 nativo. Usa lo que Neovim ya trae (`vim.pack`, LSP, Tree-sitter, diagnósticos) y suma pocos plugins.

Está dedicada a Toby, el perro del autor. Le da nombre al tema por defecto y, si agregas su foto, aparece en el tablero de inicio. Este repositorio unifica también [nvim-Toby](https://github.com/AC-Santiago/nvim-Toby), que antes era una configuración aparte.

- [Atajos de teclado](KEYBINDINGS.md)
- [Lenguajes: activar, ajustar y agregar](docs/README_LANGUAGE_SYSTEM.md)
- [Arquitectura y pruebas](docs/ARQUITECTURA.md)
- [Limpieza de paquetes de Mason](docs/MASON_CLEANUP_GUIDE.md)

## Requisitos

- Neovim 0.12 o posterior.
- Git.
- ripgrep.
- Tree-sitter CLI 0.26.1 o posterior, con `tar`, `curl` y un compilador de C. En Windows, [prepara MSVC](docs/CIERRE_MODERNIZACION.md#preparar-msvc-para-tree-sitter).
- Una [Nerd Font](https://www.nerdfonts.com/).
- Python 3 con `pip`, para las herramientas de Python que instala Mason.

Opcionales:

- lazygit, para abrirlo dentro del editor.
- Node.js y npm, para Copilot y las herramientas web.
- `gh`, para buscar issues y pull requests.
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

1. Abre `nvim`. `vim.pack` descarga los plugins que falten sin pedir confirmación.
2. Ejecuta `:LanguageToolsInstall`. Instala los servidores, formateadores, linters, depuradores y parsers de los lenguajes activos. En Windows, [configura antes Typstyle](docs/README_LANGUAGE_SYSTEM.md#ejecutables-externos-y-typstyle-en-windows).
3. Para usar Copilot, abre un archivo de código, por ejemplo uno de Lua, y ejecuta `:LspCopilotSignIn`. El comando existe solo en búferes con Copilot conectado y no está disponible en Windows.

Python, Rust, Typst y Markdown vienen activos; Rust solo fuera de Windows. Lua siempre lo está. HTML, CSS, JavaScript con TypeScript y SQL se activan en `lua/configs/languages.lua`.

En Windows no se cargan Copilot, Sidekick, la depuración, las imágenes ni la vista previa de Typst en el navegador. [Diferencias en Windows](docs/ARQUITECTURA.md#diferencias-en-windows)

### Foto en el tablero

Guarda una imagen PNG en `assets/toby.png`. Git la ignora, así que cada equipo usa la suya. Se muestra si la terminal admite el protocolo de Kitty y la ventana tiene al menos 124 columnas. En otro caso, y siempre en Windows y en Neovide, el tablero muestra el nombre de Toby en texto.

### Notas de Obsidian

La integración se carga si existe la carpeta de la bóveda. Por defecto es `~/Escritorio/Notas/ZenVault`. Para usar otra:

```bash
export OBSIDIAN_VAULT_PATH=~/ruta/a/tu/boveda
```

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
| Markdown | [markview.nvim](https://github.com/OXY2DEV/markview.nvim), [obsidian.nvim](https://github.com/obsidian-nvim/obsidian.nvim) |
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
│   ├── toby/              Paleta y resaltados del tema
│   ├── profiles/          Perfil nvim-docs
│   └── utils/             Registro, instalación y limpieza de herramientas
├── colors/toby.lua        Tema por defecto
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

Dominio público, según [LICENSE](LICENSE) (Unlicense).
