# Neovim Configuration

Personal Neovim configuration based on NvChad for Linux and native Windows x64.

For writing Markdown and Typst on a restricted Windows laptop, use the
[documentation profile](docs/NEOVIM_DOCS_WINDOWS.md). Activate it before the first
launch with `NVIM_APPNAME=nvim-docs` for offline spelling, Blink completion, Oil, and
Snacks search. Portable executables add Markdown and Typst LSP support or Typst PDF preview.

## Requirements

- **Neovim 0.12+**
- **Git**
- **Tree-sitter CLI 0.26.1+, tar and curl** (use the x64 CLI on Windows x64 when installing parsers)
- **Node.js & npm** (for Copilot and Node-based language tools)
- **Python 3 & pip** (Mason installs Pyrefly in a Python virtual environment)
- **C compiler** (GCC or Clang on Linux, MSVC in an initialized developer shell on Windows x64). [Windows parser setup](docs/CIERRE_MODERNIZACION.md#preparar-msvc-para-tree-sitter)
- **Nerd Font** (recommended: JetBrainsMono Nerd Font)
- **Make** (optional tokenizer build outside Windows)
- **ripgrep**
- **fd-find**
- **luarocks**

### Optional for Python Development

```bash
# Install uv (Python package manager)
curl -LsSf https://astral.sh/uv/install.sh | sh

# Python provider for Neovim
uv tool install pynvim

# Marimo (modern reactive notebooks - alternative to Jupyter)
uv tool install marimo
```

## Features

### AI Integration
- **Copilot** - Code completion via copilot.lua
- **CopilotChat** - GitHub Copilot chat in Neovim
  - Requires: Copilot Chat in IDE enabled at github.com/settings/copilot
  - Run `:CopilotChatModels` and follow the sign-in prompt if shown. Select an available model for the current session. The plugin uses its own default until you select one.

### Language Support
- **Lua** - Lua Language Server and StyLua. [Setup and verification](docs/README_LANGUAGE_SYSTEM.md#lua-language-server)
- **Python** - LSP (pyrefly, ruff), DAP (debugpy), formatting, linting, uv
- **Rust** - LSP and DAP via Rustaceanvim on Linux
- **Typst** - LSP and preview
- **HTML/CSS/JS/TS** - Opt-in LSP, formatting, and linting. [Windows setup](docs/README_LANGUAGE_SYSTEM.md#web-opcional-en-windows)
- **SQL** - Opt-in LSP and formatting. [Linux setup](docs/README_LANGUAGE_SYSTEM.md#sql-opcional-en-linux)
- **Markdown** - LSP, Obsidian.nvim integration, rendering

### Data Science
- **uv.nvim** - Python environment management
- **Marimo** - Modern reactive notebooks (replaces Jupyter, see below)

### Productivity
- **Telescope** - Fuzzy finding, grep, buffers, etc.
- **Neo-tree** - File explorer
- **Oil** - File explorer with git integration
- **Noice** - Better notifications and messages
- **ufo** - Code folding
- **blink.cmp** - Enhanced completion
- **Conform** - Code formatting
- **nvim-lint** - Linting
- **Mason** - LSP/DAP/Linter management

### Note-taking
- **Obsidian.nvim** - Obsidian vault integration with custom frontmatter
  - Configure vault path via `OBSIDIAN_VAULT_PATH` environment variable

## Installation

```bash
git clone --branch main https://github.com/AC-Santiago/nvim.git ~/.config/nvim
nvim  # Lazy will auto-install plugins on first run
```

On native Windows, run this from PowerShell with Git and Neovim on PATH.

```powershell
git clone --branch main https://github.com/AC-Santiago/nvim.git (Join-Path $env:LOCALAPPDATA 'nvim')
nvim
```

Use `:terminal` to open a terminal inside the editor. The Windows startup profile skips Copilot completion, Sidekick, DAP, image rendering and Typst browser preview. Copilot Chat loads on demand with `:CopilotChatModels`. Its tokenizer build is optional and runs automatically only outside Windows.

On Windows, use the Lua and Markdown parsers bundled with Neovim and run `:TSInstall python typst` for the additional parsers. Run `:lua vim.print(require("configs.treesitter").parsers())` for the list suggested by the current profile. The editor can open and save files while their parsers are missing. Use `:PythonPath` to inspect the selected provider interpreter.

Run `:LanguageToolsInstall` after first launch to provision the default language tools. On Windows, [configure the official x64 Typstyle executable](docs/README_LANGUAGE_SYSTEM.md#ejecutables-externos-y-typstyle-en-windows) before running the command.

For HTML, CSS, JavaScript, or TypeScript on Windows, enable the relevant profiles, run `:LanguageToolsInstall`, and verify the tools in a disposable profile. [Windows web setup and verification](docs/README_LANGUAGE_SYSTEM.md#web-opcional-en-windows)

## Keybindings

> `<Space>` is the leader key. `<leader>` in this table refers to Space.

### General

| Key | Mode | Description |
|-----|------|-------------|
| `<Space>` | Normal | Leader key |
| `\` | Normal | Local leader |
| `;` | Normal | Enter command mode |
| `jk` | Insert | Exit to Normal |
| `<Esc>` | Normal | Clear highlights |
| `<C-s>` | Normal | Save file |
| `<C-h/j/k/l>` | Insert | Move in line |
| `<C-h/j/k/l>` | Normal | Switch window |
| `zR` | Normal | Open all folds |
| `zM` | Normal | Close all folds |

### File Exploration

| Key | Mode | Description |
|-----|------|-------------|
| `<C-n>` | Normal | Toggle Neo-tree |
| `<leader>e` | Normal | Focus Neo-tree |
| `-` | Normal | Open parent (Oil) |

### Telescope

| Key | Mode | Description |
|-----|------|-------------|
| `<leader>ff` | Normal | Find files |
| `<leader>fa` | Normal | Find all files |
| `<leader>fw` | Normal | Live grep |
| `<leader>fb` | Normal | Find buffers |
| `<leader>fo` | Normal | Recent files |
| `<leader>fz` | Normal | Search in buffer |
| `<leader>cm` | Normal | Git commits |
| `<leader>gt` | Normal | Git status |
| `<leader>th` | Normal | NvChad themes |

### LSP

| Key | Mode | Description |
|-----|------|-------------|
| `<leader>fm` | Normal | Format file |
| `<leader>ds` | Normal | Diagnostics loclist |
| `<leader>ca` | Normal/Visual | Code actions |
| `gr` | Normal | References |
| `gi` | Normal | Implementation |
| `<leader>ih` | Normal | Toggle inlay hints |

### Git

| Key | Mode | Description |
|-----|------|-------------|
| `<leader>lg` | Normal | Open LazyGit |
| `<leader>ga` | Normal | Git fetch all |
| `<leader>gl` | Normal | Git pull |

### Debugging (DAP)

| Key | Mode | Description |
|-----|------|-------------|
| `<localleader>db` | Normal | Toggle breakpoint |
| `<localleader>dc` | Normal | Continue |
| `<localleader>di` | Normal | Step into |
| `<localleader>do` | Normal | Step out |
| `<localleader>dO` | Normal | Step over |
| `<localleader>dt` | Normal | Terminate |

### Terminal

| Key | Mode | Description |
|-----|------|-------------|
| `<C-x>` | Terminal | Escape terminal mode |
| `<leader>h` | Normal | New horizontal terminal |
| `<leader>v` | Normal | New vertical terminal |
| `<A-h>` | Normal/Term | Toggle horizontal |
| `<A-v>` | Normal/Term | Toggle vertical |
| `<A-i>` | Normal/Term | Toggle floating |

### Obsidian

| Key | Mode | Description |
|-----|------|-------------|
| `<leader>on` | Normal | New note |
| `<leader>oo` | Normal | Open in Obsidian app |
| `<leader>os` | Normal | Search notes |
| `<leader>oq` | Normal | Quick switch |
| `<leader>ot` | Normal | Today's note |
| `<leader>oy` | Normal | Yesterday's note |
| `<leader>ob` | Normal | Backlinks |
| `<leader>ol` | Normal | Links in note |
| `<leader>og` | Normal | Search by tags |
| `<leader>oc` | Normal | Toggle checkbox |
| `<leader>op` | Normal | Paste image |
| `<leader>oT` | Normal | Insert template |

### AI (CopilotChat)

| Key | Mode | Description |
|-----|------|-------------|
| `<leader>cc` | Normal | Open chat |
| `<leader>ce` | Normal/Visual | Explain code |
| `<leader>ct` | Normal/Visual | Generate tests |
| `<leader>cr` | Normal/Visual | Review code |
| `<leader>cf` | Normal/Visual | Fix code |
| `<leader>cd` | Normal/Visual | Generate docs |

### Utilities

| Key | Mode | Description |
|-----|------|-------------|
| `<leader>cp` | Normal | Color picker (Minty) |
| `<localleader>cp` | Normal | Save color |
| `<leader>snl` | Normal | Noice last message |
| `<leader>snh` | Normal | Noice history |

## Project Structure

```
~/.config/nvim/
├── init.lua              # Entry point
├── lazy-lock.json        # Plugin lock file
├── .stylua.toml          # Lua formatter config
├── lua/
│   ├── chadrc.lua        # NvChad config overrides
│   ├── options.lua        # Neovim options
│   ├── mappings.lua       # Keybindings
│   ├── autocmds.lua       # Autocommands
│   ├── configs/           # Plugin configurations
│   │   ├── lsp.lua
│   │   ├── conform.lua
│   │   ├── lint.lua
│   │   ├── treesitter.lua
│   │   └── ...
│   ├── plugins/           # Plugin definitions (per language)
│   │   └── lang/
│   │       ├── python/
│   │       ├── rust/
│   │       ├── typst/
│   │       └── ...
│   ├── utils/             # Utility modules
│   │   ├── lang_loader.lua
│   │   └── mason_cleanup.lua
│   └── themes/            # Custom themes
├── docs/                  # Documentation
│   ├── README_LANGUAGE_SYSTEM.md
│   └── MASON_CLEANUP_GUIDE.md
└── spell/                  # Spelling dictionaries
```

## Configuration

### Environment Variables

```bash
# Obsidian vault path (optional, defaults to ~/Escritorio/Notas/SantiagoAC-Vault/)
export OBSIDIAN_VAULT_PATH=~/path/to/your/vault/
```

### Languages System

Set enabled languages and declare their tools in `lua/configs/languages.lua`. Markdown, Python and Typst are enabled by default. Run `:LanguageToolsInstall` to install missing tools. Disabling a profile stops tool activation after restart. Use the manual cleanup command to review and remove unused Mason packages. [Language system](./docs/README_LANGUAGE_SYSTEM.md) · [Manual cleanup](./docs/MASON_CLEANUP_GUIDE.md)

### Custom Themes

The theme is set to "toby-theme" in `lua/chadrc.lua`.

### Statusline

Uses "vscode_colored" theme from NvChad.

## Marimo Notebooks

[Marimo](https://marimo.io) is a modern reactive Python notebook that replaces Jupyter. It offers:

- **Reactive execution** - cells automatically re-run when dependencies change
- **Git-friendly** - notebooks are pure Python `.py` files
- **Deployable** - run as scripts or web apps
- **Modern editor** - vim keybindings, AI integration, variable explorer

```bash
# Create a new Marimo notebook
uv venv
source .venv/bin/activate
uv pip install marimo
marimo edit

# Or run an existing notebook
marimo run notebook.py
```

## Troubleshooting

### Update plugins
```
:Lazy sync
```

### Copilot authentication issues
```
:Copilot auth
```
Make sure Copilot Chat in IDE is enabled at github.com/settings/copilot

### Clean Mason tools
```lua
:lua require('utils.lang_loader').manual_cleanup()
```

### Check language state
```lua
:lua vim.print(require('utils.lang_loader').get_state_info())
```

## License

MIT
