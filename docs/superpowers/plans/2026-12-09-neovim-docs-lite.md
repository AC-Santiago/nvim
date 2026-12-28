# Plan de implementación del modo documentación de Neovim

> Ejecutar por tareas con `superpowers:executing-plans`. Usar `superpowers:test-driven-development` para las regresiones y `superpowers:verification-before-completion` para la aceptación.

El portátil de trabajo debe poder abrir, escribir y guardar documentos Markdown y Typst desde el primer arranque, con corrección ortográfica local y una forma sencilla de ver el PDF de Typst. El plan parte de `develop` en `163a673`. La misma copia del código admite los dos modos y el perfil completo sigue siendo el predeterminado.

## Diseño

**Decisión propuesta.** Usar `NVIM_APPNAME=nvim-docs` como único selector. Neovim busca la configuración bajo ese nombre y aísla datos, estado y caché. El `init.lua` entra al modo documentación antes de cualquier inicialización del perfil completo. Markdown aprovecha el runtime incluido de Neovim. Typst usa la sintaxis incluida y ofrece una vista PDF bajo demanda con el ejecutable oficial. [Directorios estándar de Neovim](https://neovim.io/doc/user/starting.html#base-directories)

Un perfil reducido dentro de Lazy conservaría más interfaz de NvChad a cambio de distribuir el gestor, sus plugins y sus datos. Un `init` alternativo con `-u` exigiría fijar tanto la ruta de configuración como los directorios de datos. Seleccionar por nombre de aplicación reduce el arranque a una condición y aísla los perfiles con mecanismos nativos.

| Uso | Resultado previsto | Requisito adicional |
| --- | --- | --- |
| Navegar por notas | Dashboard de Snacks, explorador Oil, búsqueda de archivos y texto, selector de temas | Dos paquetes Lua locales y Ripgrep portátil para la búsqueda |
| Escribir `.md` | Resaltado, presentación en el buffer con Markdown nativo, índice `gO`, ajuste visual de línea, ortografía y sugerencias | Ninguno |
| Escribir `.typ` | Resaltado nativo, ajuste visual de línea, ortografía y sugerencias | Ninguno |
| Vista previa Typst | Guardar y ejecutar `:TypstPreview` o `<Space>tp` para compilar la versión guardada y abrir el PDF temporal | Un `typst.exe` portátil y el visor PDF predeterminado de Windows |

### Límites de la primera versión

- Windows 11 x64 nativo y Neovim 0.12+. Instalación por ZIP o copia de archivos en directorios del usuario, con los ejecutables aprobados para el equipo. El flujo puede partir de un Neovim ya disponible.
- Cero descargas automáticas. Snacks y Oil se preparan antes del arranque y se cargan desde la carpeta del perfil. El modo documentación usa solo el dashboard y el buscador de Snacks, junto con Oil. Git, Node, Python, Mason, IA, compiladores y fuentes especiales quedan fuera de los requisitos.
- Español como idioma inicial, diccionario del repositorio y sugerencias con `z=`. Las palabras aprendidas con `zg` se guardan en los datos del modo documentación. Para un documento en inglés, `:setlocal spelllang=en` usa el diccionario incluido en Neovim.
- El preview requiere una acción explícita por cada revisión. Compilar un documento autónomo funciona sin conexión. Los documentos con un `@preview/…` sin caché pueden hacer que Typst intente obtener ese paquete cuando el usuario pide compilar. La guía indicará cómo trabajar con plantillas autónomas o dependencias ya disponibles. [Paquetes de Typst](https://github.com/typst/packages#usage)
- La disponibilidad en el portátil depende de que la política de TI permita ejecutar los ZIP aprobados y abrir archivos PDF. La aceptación se hace con cuenta estándar y sin cambiar esa política. [Neovim portátil para Windows](https://github.com/neovim/neovim/blob/master/INSTALL.md#zip) · [Binarios oficiales de Typst](https://github.com/typst/typst/releases)

## Tarea 1. Arranque aislado y edición de documentos

**Archivos** — `init.lua`, `lua/profiles/docs.lua` (nuevo), `after/ftplugin/markdown.lua`, `after/ftplugin/typst.lua` y `tests/neovim_docs_smoke.lua` (nuevo).

- [x] **Crear el smoke y comprobar el fallo.** En un perfil limpio llamado `nvim-docs`, verificar que el arranque y la edición con Git ausente del PATH no instalan plugins. Comprobar `package.loaded.lazy == nil`, ausencia de `Lazy` y `LanguageToolsInstall`, ausencia de autocmd de descarga para `SpellFileMissing` y ausencia de `lazy` y `mason` bajo `stdpath("data")`. Ejecutar inicialmente con red bloqueada y límite de tiempo. El arranque actual llega a `bootstrap_lazy` y falla en ese entorno.
- [x] **Añadir el selector.** Al comienzo de `init.lua`, atender solo el valor exacto `nvim-docs`, ejecutar `require("profiles.docs").setup()` y retornar. Cualquier otro nombre conserva el flujo actual, incluidos los nombres temporales usados por los smokes del perfil completo.
- [x] **Configurar el modo docs.** `setup()` fija el líder en espacio, desactiva la carga automática de plugins de inicio con `loadplugins=false`, desactiva los proveedores externos y usa un esquema incluido en Neovim. Cada uno de los dos `after/ftplugin` llama a `require("profiles.docs").prose()` y retorna antes de los requisitos del perfil completo cuando corresponde. `prose()` aplica `spelllang=es`, `spell`, `wrap` y `linebreak` locales y añade su reversión al `undo_ftplugin` existente. En Markdown aplica `conceallevel=2` y deja el parser e índice al runtime. En Typst usa su sintaxis integrada.
- [x] **Hacer pasar el smoke.** Abrir y guardar un `.md` y un `.typ` en una ruta con espacios y tildes. Comprobar el tipo de archivo, las opciones locales, y que `spellbadword("documentación")` descarta un falso positivo y `spellbadword("ortografíia")` detecta el error. Agregar una palabra con `zg` y verificar tras reiniciar que persiste bajo los datos de `nvim-docs`. Abrir un archivo de texto plano en la misma ventana y verificar que la ortografía de prosa no se propaga. Revisar que saltar de línea visual no inserta saltos en el archivo.

Ejecutar el smoke como `nvim --headless -u init.lua -i NONE -n -l tests/neovim_docs_smoke.lua`, desde la raíz de la copia de prueba instalada como configuración de `nvim-docs` y con `NVIM_APPNAME=nvim-docs`. `-l` requiere `-u` para cargar la configuración. Debe salir con código 0 después de las aserciones. Repetir el inicio normal sin `-u` ni `-l` en la aceptación de Windows para probar el descubrimiento real del perfil. Usar directorios de usuario desechables en Linux y una cuenta de prueba o VM en Windows.

## Tarea 2. Vista previa PDF de Typst

**Archivos** — `lua/profiles/docs.lua`, `after/ftplugin/typst.lua` y `tests/neovim_docs_smoke.lua`.

- [x] **Extender el smoke y comprobar el fallo.** En un buffer Typst comprobar que existe el comando local `:TypstPreview`, que un ejecutable ausente produce una indicación de instalación y que el comando en un buffer nuevo o modificado pide guardarlo. Interceptar `vim.system` y `vim.ui.open` para verificar la llamada por argumentos, el directorio de trabajo y la apertura exclusiva tras compilación correcta.
- [x] **Registrar el comando y su mapa local.** `require("profiles.docs").typst_preview(bufnr)` recibe el buffer al invocar el comando. Exige un archivo `.typ` guardado y sin cambios pendientes. Usa el binario instalado manualmente en `stdpath("data") .. "/bin/typst.exe"` en Windows o `stdpath("data") .. "/bin/typst"` en Linux. La resolución usa esa ruta absoluta y evita depender del directorio del documento o el PATH.
- [x] **Compilar y abrir.** Reservar una ruta PDF única con `vim.fn.tempname() .. ".pdf"`. Ejecutar `typst compile <origen absoluto> <PDF temporal>` de manera asíncrona con `vim.system`, pasando cada argumento por separado y usando como directorio de trabajo la carpeta del documento. En éxito, solicitar la apertura con `vim.ui.open`. En Windows, pasar como `cmd` la ruta absoluta de `explorer.exe` bajo `SystemRoot` para entregar el PDF al sistema sin interpretar su ruta con `cmd.exe`. Mostrar la ruta del PDF al usuario para que pueda abrirlo manualmente si el visor falla. Ante un fallo de compilación o de lanzamiento de Typst, mostrar el error. La salida temporal permite repetir el preview con la ventana anterior abierta y protege los PDF del proyecto. [CLI de Typst](https://github.com/typst/typst#usage) · [Apertura de archivos en Neovim](https://neovim.io/doc/user/lua.html#vim.ui.open())
- [ ] **Comprobar el flujo completo.** Pasar el smoke. En Windows, abrir con el visor predeterminado el PDF de un documento autónomo con texto en español, una imagen local y una carpeta con espacios y tildes. Guardar otra versión y comprobar que el siguiente PDF refleja el cambio. Probar sintaxis inválida, ejecutable ausente y visor no disponible o con apertura fallida. Verificar que se puede seguir editando después de cada error y que un PDF existente con el mismo nombre que el documento conserva sus bytes.

## Tarea 3. Instalación y aceptación en Windows

**Archivos** — `README.md` y `docs/NEOVIM_DOCS_WINDOWS.md` (nuevo).

- [x] **Escribir la guía por ZIP.** Enlazarla desde el README antes de los requisitos del perfil completo. Indicar cómo extraer la distribución oficial de Neovim en una carpeta del usuario y copiar el contenido del ZIP del repositorio a `%LOCALAPPDATA%\nvim-docs`, con `init.lua` y `spell\` en el nivel correcto. Para el preview, indicar dónde copiar el binario oficial. En Windows, el destino por defecto es `%LOCALAPPDATA%\nvim-docs-data\bin\typst.exe`. Mostrar cómo consultar `stdpath("config")` y `stdpath("data")` si el entorno redefine rutas. Incluir los atajos de ortografía, índice y preview.
- [x] **Documentar el inicio antes de la primera ejecución.** Mostrar este ejemplo ajustando la ruta al ZIP extraído. El valor se restaura al cerrar Neovim para que otras invocaciones de la misma consola usen su perfil habitual.

  ```powershell
  $docsPreviousApp = $env:NVIM_APPNAME
  try {
      $env:NVIM_APPNAME = 'nvim-docs'
      & "$env:LOCALAPPDATA\Programs\nvim-win64\bin\nvim.exe" 'informe.md'
  } finally {
      $env:NVIM_APPNAME = $docsPreviousApp
  }
  ```

- [ ] **Aceptar en una sesión limpia.** En Windows 11 x64 con cuenta estándar, copiar los ZIP aprobados, iniciar sin red y sin herramientas de desarrollo y ejecutar las tareas de edición y preview. Registrar las versiones y las rutas de los ejecutables. Comprobar que iniciar, abrir, editar y guardar solo usan archivos locales y que Typst aparece como proceso hijo únicamente al pedir preview. Si la política corporativa bloquea un binario, registrar ese requisito como pendiente de TI.
- [x] **Revisar el perfil completo.** Iniciar una copia ya provisionada sin el selector `nvim-docs` y ejecutar el arranque y `tests/neovim_language_smoke.lua` según la guía existente. Confirmar que Markdown y Typst del perfil completo conservan su ruta actual y que `lazy-lock.json` queda fuera del cambio. Los dos modos pueden coexistir desde la misma revisión de `develop`. [Guía de verificación existente](../../CIERRE_MODERNIZACION.md)

## Verificación de la implementación

En Linux, Neovim 0.12.5 arrancó normalmente con un perfil desechable, sin red ni Git en el PATH. La prueba abrió y guardó ambos formatos y verificó que una palabra añadida con `zg` persistía después de reiniciar. Typst 0.14.2 generó dos PDF distintos para dos versiones de un archivo con imagen local, en rutas con espacios y tildes. Un error posterior de sintaxis se mostró sin abrir un PDF y el PDF del proyecto conservó sus bytes. La integración con el visor se comprobó con una sustitución de prueba.

El smoke del perfil completo pasó en Linux para Markdown, Python, Typst y Lua. Quedan pendientes la apertura con el visor real en Windows y el primer arranque sin red con cuenta estándar en ese sistema.

## Ajuste de interfaz y navegación

El usuario pidió recuperar el dashboard, Oil, la búsqueda de archivos y de texto y el selector de temas. Usar Snacks para el dashboard y el buscador permite mantener los atajos de Telescope sin añadir otro plugin. Toby reutiliza los resaltados de la configuración existente, y el selector ofrece también los esquemas normales de Neovim.

- [x] Cargar solo los dos paquetes locales del perfil y comprobar que una copia sin ellos todavía permite escribir y abrir un PDF de Typst. Mantener el arranque del perfil completo y su lockfile.
- [x] Conservar `-` para Oil y `<Space>ff`, `<Space>fw`, `<Space>fb`, `<Space>fo`, `<Space>fz` y `<Space>th` para archivos, texto, buffers, recientes, líneas y temas. Abrir el dashboard al iniciar sin un archivo y dejar que se abra el documento directamente cuando venga en la línea de comandos.
- [x] Preparar un ZIP del perfil para Windows con Snacks 2.32.0 (`e620d0144be6c3fba16026e94a98d4a56d56f1d1`), Oil (`d3733d933833a0e59b813ecec99341527adf0c28`) y Ripgrep 15.1.0 x64 MSVC. Verificar en Linux sin red el dashboard, Oil, la búsqueda con Ripgrep y los resaltados de Toby.
- [ ] Probar el ZIP en el portátil con Windows nativo, incluido el Ripgrep x64 y la apertura del visor PDF.

Con el ZIP extraído, se verificaron Oil, la búsqueda de archivos y texto, Toby y la edición en Linux con Ripgrep nativo. Una sesión interactiva sin red mostró el dashboard al iniciar sin argumentos y abrió Markdown directamente al iniciar con un archivo. Se comprobó el ejecutable de Ripgrep de Windows con el SHA-256 oficial y su arquitectura x64. El smoke del perfil completo volvió a pasar.

## Ajuste de autocompletado y LSP

- [x] Empaquetar Blink 1.10.2, revisión `78336bc89ee5365633bcf754d93df01678b5c08f`, en `pack/docs/opt/blink.cmp`. Usar su motor Lua y limitarlo a Markdown y Typst, con sugerencias de buffer, rutas y LSP.
- [x] Reutilizar las configuraciones LSP de Markdown Oxide y Tinymist. Activar cada servidor desde el ejecutable portátil en los datos del perfil. Verificar que ambos se conectan sin red y que Tinymist devuelve una función en una solicitud de autocompletado.
- [x] Dejar una guía de Windows con requisitos, dos comandos de inicio y una tabla de ejecutables opcionales.
- [ ] Probar Blink y el LSP con los ejecutables portátiles en Windows nativo.

Con el ZIP extraído en Linux y la red aislada, una sesión con interfaz mostró sugerencias automáticas del buffer en Markdown y de Tinymist en Typst. El smoke con ambos servidores comprobó la conexión de Markdown Oxide y Tinymist y la capacidad de autocompletado anunciada por Blink. El smoke del perfil completo volvió a pasar.
