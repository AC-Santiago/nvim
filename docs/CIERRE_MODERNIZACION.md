# Cierre del flujo de diseño "modernization"

Resumen de la documentación del flujo de diseño que se eliminó del árbol de trabajo en la
limpieza del residuo EGM. El detalle completo sigue disponible en el historial de git.

## Qué buscaba el flujo

Modernizar la configuración de Neovim para usarla igual en Linux y en Windows nativo
(sin WSL), y convertir la declaración de un lenguaje en condición suficiente para conectar
su servidor LSP, su formateador y su linter.

## Estado

- **Cerrado el 2026-11-23.** Los flujos requeridos quedaron aceptados.
- Verificación en Linux: Ubuntu 26.04.1 x86_64 con Neovim 0.12.5, Tree-sitter CLI 0.27.2,
  Python 3.14.4 y Node.js 24.20.0.
- Windows 11 nativo: arranque confirmado por el autor, con los prerrequisitos de
  compilador para los parsers de Tree-sitter y Pyrefly como dependencia de Python.

## Qué quedó en el repositorio

El resultado del flujo es código, no documentación:

- Registro declarativo de lenguajes en `lua/configs/languages.lua` y su inventario en
  `lua/utils/language_registry.lua`.
- Resolución y validación de ejecutables en `lua/utils/language_tools.lua`, incluido el
  contrato npm para las herramientas web de Windows.
- Aprovisionamiento bajo demanda con `:LanguageToolsInstall` y limpieza manual de Mason
  con línea base persistida.
- Configuración LSP nativa en `lsp/` en lugar de adaptadores de Mason por servidor.

La documentación vigente asociada es [README_LANGUAGE_SYSTEM.md](./README_LANGUAGE_SYSTEM.md),
[MASON_CLEANUP_GUIDE.md](./MASON_CLEANUP_GUIDE.md) y [ARQUITECTURA.md](./ARQUITECTURA.md).

## Prerrequisitos y verificación en Windows

Estos pasos se conservan porque la guía de lenguajes sigue enlazándolos.

### Preparar MSVC para Tree-sitter

Solo hace falta para los parsers que no
[se descargan ya compilados](./README_LANGUAGE_SYSTEM.md#parsers-en-windows-sin-compilador).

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

### Ejecutar la aceptación en PowerShell

Instala Python para Windows antes de `:LanguageToolsInstall`: Mason instala Pyrefly desde
PyPI en un entorno virtual.

```powershell
python --version
python -m pip --version
```

1. Abre, guarda y ejecuta `:terminal` antes de instalar herramientas. Comprueba
   `:PythonPath` con y sin un entorno virtual.
2. Prepara el
   [Typstyle x64 oficial](./README_LANGUAGE_SYSTEM.md#ejecutables-externos-y-typstyle-en-windows)
   y reinicia Neovim con la ruta absoluta configurada. Espera el aviso de que los
   parsers están instalados y ejecuta `:LanguageToolsInstall`. Comprueba en `:Mason` que se
   instalaron Lua LS, Markdown Oxide, Pyrefly, Ruff y Tinymist. Ante un fallo, consulta
   `:MasonLog` y repite el comando después de corregirlo.
3. Abre un archivo `.typ` y comprueba en `:ConformInfo` que el formateador `typstyle`
   está disponible con la ruta configurada. Registra el nombre del ejecutable, su SHA-256,
   la versión y el código de salida.
4. Ejecuta el smoke y registra el código de salida:

   ```powershell
   nvim --headless -i NONE -n -c "luafile tests/neovim_language_smoke.lua"
   $LASTEXITCODE
   ```

   Un resultado `0` confirma los cinco parsers, los LSP y el formato de Typst sin respaldo
   del LSP.

### Cierre EGM

El 23 de noviembre de 2026 el usuario confirmó que la configuración funcionaba en su equipo
físico con Windows 11 después de resolver la arquitectura de Tree-sitter y el requisito de
Python. Esa confirmación constituye la aceptación de los flujos principales en Windows.

En Linux se volvieron a ejecutar las siete pruebas focalizadas y el smoke con los binarios
reales sobre `develop` en `0ab1a2b`. El smoke terminó con código `0` y confirmó
Markdown, Python, Typst y Lua.

Quedan como seguimientos: el ejercicio de Go en Windows, la comprobación autenticada de
Sidekick Next Edit Suggestions y los detalles de diagnóstico para fallos de procesos LSP.

## Actualización y reversión

- La reversión se hace como un conjunto: configuración, `nvim-pack-lock.json`, checkouts de
  plugins, paquetes y enlaces de Mason, parsers y la línea base de estado de lenguajes.
  Restaurar solo una parte deja el perfil inconsistente.
- La comprobación se hizo sobre una copia de los datos anteriores, en las rutas de
  configuración y datos originales, con un espacio de montaje aislado y sin red. Las
  funciones opcionales que requieren red (descarga de Copilot, websocat) pueden fallar sin
  afectar al resto del editor.
- Tras revertir, repite los flujos de lenguaje y compara los paquetes y parsers instalados
  con la línea base.

## Documentación eliminada

Se borraron los artefactos de revisión y diseño del flujo cerrado:

- Reportes de revisión en la raíz (`comprehension_report.md`, `critic_report.md`,
  `zoom_out_report.md`, `intermediate_zoom_out_report.md`, `goldfish_review_report.md`,
  `implementation_readiness_report.md`, `design_draft.md`, `concepts_brief.md`).
- Informes de divergencia `2026-11-21_DRIFT_REPORT.md`, `2026-11-22_DRIFT_REPORT.md` y
  `2026-11-23_DRIFT_REPORT.md`.
- Los cinco documentos de `docs/designs/neovim-modernization*`.
- Los contratos `EGM.md` por carpeta, consolidados en [ARQUITECTURA.md](./ARQUITECTURA.md).

El flujo **windows-web-rust** sigue abierto (`docs/designs/neovim-windows-web-rust.md`, en
estado *Proposed*) y su contenido no se modificó. Las referencias que apuntaban a los
documentos eliminados se reapuntaron a este resumen y a [ARQUITECTURA.md](./ARQUITECTURA.md).
