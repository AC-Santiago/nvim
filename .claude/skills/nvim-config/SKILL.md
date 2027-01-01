---
name: nvim-config
description: Trabajar en la configuración personal de Neovim de este repositorio (~/.config/nvim). Úsala siempre que se pida agregar, quitar, ajustar, depurar, revisar o explicar algo de ella, por ejemplo plugins, atajos, lenguajes, LSP, formateadores, linters, depuración, temas, tablero, barra de estado, CLI de IA, el perfil nvim-docs o el soporte de Windows, aunque solo se diga «mi nvim», «mi editor» o «instala este plugin».
---

# Configuración de Neovim

Base propia sobre lo nativo de Neovim 0.12 (`vim.pack`, `vim.lsp`, Tree-sitter). No usa NvChad ni lazy.nvim, así que los ejemplos de los README de plugins hay que traducirlos.

## Antes de editar

1. Mira `git status` y la rama. Los cambios sin confirmar son del usuario: no los descartes.
2. Lee la sección que toca de `docs/ARQUITECTURA.md`. Es la descripción vigente; las decisiones viejas están en git.
3. Comprueba las API en la versión instalada, no de memoria:
   - Neovim: `$VIMRUNTIME/doc` y `$VIMRUNTIME/lua`.
   - Plugins: su código en `~/.local/share/nvim/site/pack/core/opt/<plugin>`, que es la revisión fijada.

Si Neovim o un plugin instalado ya lo resuelve, no agregues otro plugin.

## Dónde va cada cambio

| Cambio | Archivo | Actualiza también |
| --- | --- | --- |
| Plugin general | `lua/plugins/<área>.lua` | Lista de plugins de `README.md` y tabla «Plugins» de `docs/ARQUITECTURA.md` |
| Plugin de un solo lenguaje | campo `plugins` de `lua/langs/<lenguaje>.lua` | Lo mismo |
| Lenguaje, LSP, formateador, linter o parser | `lua/langs/<lenguaje>.lua`; se activa en `lua/configs/languages.lua` | `docs/README_LANGUAGE_SYSTEM.md` y la tabla de LSP de `docs/ARQUITECTURA.md` |
| Adaptador de depuración | `dap` del lenguaje y `lua/configs/dap/<lenguaje>.lua` | Sección «DAP» de `docs/ARQUITECTURA.md` |
| Atajo global o de LSP | `lua/mappings.lua` | `KEYBINDINGS.md` |
| Atajo que carga un plugin | `keys` de su especificación | `KEYBINDINGS.md` |
| Opción del editor | `lua/options.lua` | |
| Programa externo que hace falta | `lua/configs/health.lua` | «Requisitos» de `README.md` |
| Color o dibujo | `lua/themes/<tema>.lua`; los grupos, en `lua/themes/highlights.lua` | Comprueba `toby` y `halo` |
| Tablero, barra o pestañas | `lua/ui/` | |

La documentación se actualiza siempre, en el mismo commit que el cambio. Además de lo que indica la tabla, busca en `README.md`, `KEYBINDINGS.md` y `docs/*.md` las menciones a lo que cambió y corrige las que dejen de ser ciertas.

## Especificaciones de plugins

El cargador es `lua/pack.lua` y solo entiende los campos de su clase `pack.Spec`. Ignora en silencio los de lazy.nvim:

| lazy.nvim | Aquí |
| --- | --- |
| `opts = {...}` | `config = function() require("x").setup({...}) end` |
| `dependencies = { "autor/b" }` | `deps = { "b" }`, y `b` con su propia especificación y `lazy = true` |
| `ft = "python"` | `event = "FileType python"` |
| `event = "VeryLazy"` | `event = "Later"` |
| `enabled = false` | `cond = false` |
| `branch`, `tag`, `version = "1.*"` | `version = "rama"` o `vim.version.range("1")` |

- `require` no carga un plugin diferido. Llama antes a `require("pack").load("nombre")`.
- Al arrancar, `vim.pack` descarga lo que falta y lo anota en `nvim-pack-lock.json`. Ese cambio va en el mismo commit.
- Para quitar un plugin, borra su especificación, reinicia y ejecuta `:lua vim.pack.del({ "nombre" })`. Si no, sigue en el disco y en el lockfile.
- No actualices las demás revisiones de paso: `vim.pack.update()` solo cuando se pida.

## Lo que se rompe con facilidad

- **Atajos**: `tests/mappings_spec.lua` compara los atajos reales con las tablas de tres columnas de `KEYBINDINGS.md` y rechaza los duplicados. Busca la tecla en los dos sitios antes de asignarla.
- **Windows**: la misma configuración se usa en un Windows 11 sin permisos de administrador ni compilador de C. Protege lo que solo sirva en Linux con `vim.fn.has("win32")` y mira «Diferencias en Windows» en `docs/ARQUITECTURA.md`. Un parser nuevo de un perfil activo allí necesita su paquete en `lua/utils/windows_parsers.lua`. Desde Linux no se puede probar: dilo al entregar.
- **Perfil `nvim-docs`**: no carga `pack`, `ui` ni `mappings`, pero comparte `after/ftplugin/`, `lsp/`, `colors/` y `lua/themes/`. Un cambio ahí afecta a los dos perfiles.
- **Versiones**: el PC con Windows puede tener Neovim 0.13. Evita las API obsoletas y no dependas de módulos `vim._*` sin `pcall`.

## Estilo

- Textos visibles, `desc`, comentarios, documentación y commits en español, con tildes.
- Comenta solo el porqué que el código no muestra.
- Formato de `.stylua.toml`: 4 espacios y 120 columnas.
- La lógica nueva (ramas, procesos externos, lectura de archivos) lleva una prueba en `tests/<tema>_spec.lua`, con `assert` y sin framework. Una opción o un atajo simple no la necesita.

## Verificar

```bash
.claude/skills/nvim-config/scripts/check.sh
```

Revisa formato, lint, todas las `tests/*_spec.lua` y los smoke de lenguajes y de `nvim-docs` en unos segundos. Si el cambio se ve (tema, tablero, barra), compruébalo además en un Neovim real, porque las pruebas no miran la pantalla.

Las pruebas usan los plugins instalados y `mappings_spec` lee `stdpath("config")`, así que ejecútalo en `~/.config/nvim`, no en un worktree.

## Git

- Solo permanecen `main` y `develop`. Trabaja en una rama corta desde `develop` (`feat/…`, `fix/…`, `docs/…`), fusiónala con `--no-ff` y bórrala.
- Commits convencionales en español: `fix(ui): mostrar bien el progreso de LSP`.
- Haz commit, push o PR de `develop` a `main` solo cuando el usuario lo pida.
- El repositorio es público. Las fotos de `assets/` no se suben a ningún sitio, y una captura no debe mostrar usuario, equipo ni rutas personales.
