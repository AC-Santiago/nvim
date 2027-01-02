# Atajos de teclado

`<leader>` es la barra espaciadora y `<localleader>` es `\`. Al pulsar cualquiera de los dos y esperar,
which-key muestra lo que sigue; `<leader>ch` busca entre todos los atajos activos.

Las tablas de tres columnas son los atajos que define esta configuración: `tests/mappings_spec.lua`
comprueba que coincidan con los reales. Las de dos columnas son teclas propias de un plugin.

## Edición

| Atajo | Modo | Descripción |
| --- | --- | --- |
| `;` | Normal | Entrar a la línea de comandos |
| `jk` | Inserción | Salir a modo normal |
| `<Esc>` | Normal | Limpiar el resaltado de búsqueda |
| `<C-s>` | Normal | Guardar el archivo |
| `<C-c>` | Normal | Copiar todo el archivo |
| `<C-S-v>` | Normal, Visual, Inserción, Comandos, Terminal | Pegar del portapapeles |
| `<leader>/` | Normal, Visual | Comentar o descomentar |
| `<leader>fm` | Normal | Formatear el archivo |
| `<leader>n` | Normal | Alternar números de línea |
| `<leader>rn` | Normal | Alternar números relativos |
| `ii` `ai` | Visual | Seleccionar el bloque por sangría, sin o con sus bordes; también tras un operador, como `dii` |
| `[i` `]i` | Normal, Visual | Ir al borde superior o inferior del bloque |
| `<C-b>` `<C-e>` | Inserción | Ir al inicio o al final de la línea |
| `<C-h>` `<C-j>` `<C-k>` `<C-l>` | Inserción | Mover el cursor |

`%` salta entre paréntesis y también entre palabras que se corresponden, como `if` y `end` en Lua.
Los pliegues usan las teclas nativas: `zR` abre todos, `zM` los cierra y `za` alterna el actual.

## Búferes y ventanas

| Atajo | Modo | Descripción |
| --- | --- | --- |
| `<C-h>` `<C-j>` `<C-k>` `<C-l>` | Normal | Ir a la ventana izquierda, inferior, superior o derecha |
| `<Tab>` | Normal | Búfer siguiente |
| `<S-Tab>` | Normal | Búfer anterior |
| `<leader>b` | Normal | Búfer nuevo |
| `<leader>x` | Normal | Cerrar el búfer sin cerrar la ventana; una terminal solo se oculta |
| `<leader>z` | Normal | Modo zen |
| `<leader>Z` | Normal | Ampliar la ventana actual |
| `<leader>.` | Normal | Alternar el borrador |
| `<leader>S` | Normal | Elegir un borrador |
| `<leader>cR` | Normal | Renombrar el archivo y avisar al LSP |
| `<leader>qs` | Normal | [Recuperar la sesión](README.md#sesiones) de la carpeta |

Al cerrar el último búfer aparece el tablero.

## Archivos y búsqueda

| Atajo | Modo | Descripción |
| --- | --- | --- |
| `<C-n>` `<localleader>e` | Normal | Alternar el explorador |
| `<leader>e` | Normal | Ir al explorador, abriéndolo si hace falta |
| `-` | Normal | Abrir la carpeta contenedora con Oil |
| `<leader><space>` | Normal | Búsqueda inteligente: búferes, recientes y archivos |
| `<leader>ff` | Normal | Buscar archivos |
| `<leader>fa` | Normal | Buscar archivos, con ocultos e ignorados |
| `<leader>fg` | Normal | Buscar archivos de Git |
| `<leader>fo` | Normal | Archivos recientes |
| `<leader>fb` | Normal | Búferes abiertos |
| `<leader>fp` | Normal | Archivos de `lua/plugins`; `<C-y>` crea el que se escribió |
| `<leader>fc` | Normal | Archivos de `lua`; `<C-y>` crea el que se escribió |
| `<leader>fw` | Normal | Buscar texto en el proyecto |
| `<leader>fz` | Normal | Buscar en el búfer |
| `<leader>fh` | Normal | Buscar en la ayuda |
| `<leader>ma` | Normal | Marcas |
| `<leader>pt` | Normal | Terminales abiertas, incluidas las ocultas |
| `<leader>th` | Normal | Temas |
| `<leader>ch` | Normal | Atajos de teclado |
| `<leader>sw` | Normal, Visual | Buscar la palabra o la selección |
| `<leader>sB` | Normal | Buscar texto en los búferes abiertos |
| `<leader>sR` | Normal | Reabrir la última búsqueda |
| `<leader>s"` | Normal | Registros |
| `<leader>s/` | Normal | Historial de búsquedas |
| `<leader>sc` | Normal | Historial de comandos |
| `<leader>sC` | Normal | Comandos |
| `<leader>sa` | Normal | Autocomandos |
| `<leader>sH` | Normal | Grupos de resaltado |
| `<leader>si` | Normal | Iconos |
| `<leader>sj` | Normal | Saltos |
| `<leader>sl` | Normal | Lista de ubicaciones |
| `<leader>sq` | Normal | Lista quickfix |
| `<leader>sM` | Normal | Páginas de manual |
| `<leader>su` | Normal | Historial de deshacer |

## Código y LSP

Salvo `<leader>fm`, `<leader>/` y `<leader>ds`, los atajos de esta tabla existen solo en búferes con un servidor LSP activo.

| Atajo | Modo | Descripción |
| --- | --- | --- |
| `gd` | Normal | Ir a la definición |
| `gD` | Normal | Ir a la declaración |
| `gr` | Normal | Referencias (tras una breve pausa: `grn`, `gra` y demás nativos también funcionan) |
| `gi` | Normal | Implementaciones |
| `gai` | Normal | Llamadas entrantes |
| `gao` | Normal | Llamadas salientes |
| `<leader>D` | Normal | Definición del tipo |
| `<leader>ra` | Normal | Renombrar el símbolo |
| `<leader>ca` | Normal, Visual | Acciones de código |
| `<leader>sh` | Normal | Ayuda de firma |
| `<leader>ds` | Normal | Diagnósticos en la lista de ubicaciones |
| `<leader>ih` | Normal | Alternar pistas de tipos |
| `<leader>ss` | Normal | Símbolos del archivo |
| `<leader>sS` | Normal | Símbolos del proyecto |
| `<leader>wa` | Normal | Agregar una carpeta al proyecto |
| `<leader>wr` | Normal | Quitar una carpeta del proyecto |
| `<leader>wl` | Normal | Mostrar las carpetas del proyecto |

Los siguientes funcionan en cualquier búfer:

| Atajo | Modo | Descripción |
| --- | --- | --- |
| `]]` `[[` | Normal | Referencia siguiente o anterior de la palabra bajo el cursor |
| `<leader>sd` | Normal | Diagnósticos del proyecto |
| `<leader>sD` | Normal | Diagnósticos del búfer |

Nativos útiles: `K` muestra la documentación, `]d` y `[d` recorren los diagnósticos y `<C-w>d` muestra el actual.
En los lenguajes que ya definen `]]` y `[[`, como Markdown o Python, esas teclas saltan entre secciones.

### Rust

| Atajo | Modo | Descripción |
| --- | --- | --- |
| `K` `<localleader>rh` | Normal | Documentación con acciones |
| `<leader>tt` | Normal | Ejecutar pruebas |
| `<localleader>rr` | Normal | Ejecutar un objetivo |
| `<localleader>rca` | Normal | Acciones de código agrupadas |
| `<localleader>rem` | Normal | Expandir la macro |
| `<localleader>rj` | Normal | Unir líneas |
| `<localleader>rd` | Normal | Mostrar el diagnóstico completo |
| `<localleader>ree` | Normal | Explicar el error |
| `<localleader>rpm` | Normal | Ir al módulo padre |
| `<localleader>rc` | Normal | Abrir `Cargo.toml` |
| `<localleader>roc` | Normal | Abrir la documentación en docs.rs |

En Rust, `<localleader>da` elige un objetivo para depurar en lugar de pedir argumentos.

### Python

`<localleader>x` abre el menú de uv.nvim en archivos Python; sus opciones continúan con esa misma tecla.

## Completado

| Tecla en inserción | Acción |
| --- | --- |
| `<CR>` | Aceptar la opción elegida |
| `<Tab>` / `<S-Tab>` | Opción siguiente o anterior; sin menú, saltar entre campos del snippet |
| `<C-n>` / `<C-p>` | Opción siguiente o anterior |
| `<C-Space>` | Abrir el menú o alternar la documentación |
| `<C-e>` | Cerrar el menú; sin menú, ir al final de la línea |
| `<C-b>` / `<C-f>` | Desplazar la documentación |

## IA

| Atajo | Modo | Descripción |
| --- | --- | --- |
| `<C-y>` | Normal, Inserción | Aplicar la edición sugerida por Copilot; en inserción, si no hay, aceptar su texto o la opción del menú |
| `<C-.>` | Normal, Visual, Inserción, Terminal | Alternar la CLI de IA |
| `<leader>aa` | Normal | Alternar la CLI de IA |
| `<leader>as` | Normal | Elegir la CLI entre las instaladas |
| `<leader>ad` | Normal | Cerrar la CLI |
| `<leader>at` | Normal, Visual | Enviar la posición o la selección |
| `<leader>af` | Normal | Enviar el archivo |
| `<leader>av` | Visual | Enviar la selección |
| `<leader>ap` | Normal, Visual | Elegir un prompt |
| `<leader>ag` | Normal | Alternar Gemini |
| `<leader>ao` | Normal | Alternar OpenCode |
| `<leader>an` | Normal | [Agregar una CLI propia](README.md#cli-de-ia) con el comando que la abre |
| `<leader>ah` | Normal, Visual | Enviar el archivo o las líneas elegidas a una IA abierta en herdr |

En Windows, `<C-y>` solo acepta la opción del menú, porque Copilot no se carga.

## Git

| Atajo | Modo | Descripción |
| --- | --- | --- |
| `<leader>lg` | Normal | LazyGit |
| `<leader>ga` | Normal | `git fetch --all --prune` |
| `<leader>gl` | Normal | `git pull` |
| `<leader>gt` | Normal | Estado |
| `<leader>gd` | Normal | Cambios por hunk |
| `]h` `[h` | Normal | Hunk siguiente o anterior |
| `<leader>gb` | Normal | Ramas |
| `<leader>gS` | Normal | Stash |
| `<leader>cm` | Normal | Commits |
| `<leader>gf` | Normal | Historial del archivo |
| `<leader>gL` | Normal | Historial de la línea |
| `<leader>gB` | Normal, Visual | Abrir en el navegador |
| `<leader>gi` | Normal | Issues abiertos de GitHub |
| `<leader>gI` | Normal | Todos los issues de GitHub |
| `<leader>gp` | Normal | Pull requests abiertos |
| `<leader>gP` | Normal | Todos los pull requests |

Los de GitHub necesitan la herramienta `gh`.

## Terminal

| Atajo | Modo | Descripción |
| --- | --- | --- |
| `<A-h>` | Normal, Terminal | Alternar la terminal horizontal |
| `<A-v>` | Normal, Terminal | Alternar la terminal vertical |
| `<A-i>` | Normal, Terminal | Alternar la terminal flotante |
| `<leader>h` | Normal | Nueva terminal horizontal |
| `<leader>v` | Normal | Nueva terminal vertical |
| `<C-x>` | Terminal | Salir del modo terminal |

## Depuración

No disponible en Windows.

| Atajo | Modo | Descripción |
| --- | --- | --- |
| `<localleader>d` | Normal, Visual | Grupo de depuración |
| `<localleader>db` | Normal | Alternar un punto de interrupción |
| `<localleader>dB` | Normal | Punto de interrupción condicional |
| `<localleader>dc` | Normal | Iniciar o continuar |
| `<localleader>da` | Normal | Iniciar con argumentos |
| `<localleader>dC` | Normal | Continuar hasta el cursor |
| `<localleader>dg` | Normal | Saltar a la línea sin ejecutar |
| `<localleader>di` | Normal | Entrar en la función |
| `<localleader>do` | Normal | Salir de la función |
| `<localleader>dO` | Normal | Pasar a la línea siguiente |
| `<localleader>dj` `<localleader>dk` | Normal | Bajar o subir en la pila |
| `<localleader>dl` | Normal | Repetir la última sesión |
| `<localleader>dp` | Normal | Pausar |
| `<localleader>dr` | Normal | Alternar la consola |
| `<localleader>ds` | Normal | Sesión actual |
| `<localleader>dt` | Normal | Terminar |
| `<localleader>dw` | Normal | Valor bajo el cursor |

En la consola, `.` completa los comandos; las expresiones de la sesión se eligen con `<C-n>` y `<C-p>`.

## Notas (ZenNotes)

Necesitan `zn`. [Cómo añadir un vault o un servidor](README.md#notas-de-zennotes)

| Atajo | Modo | Descripción |
| --- | --- | --- |
| `<leader>ov` | Normal | Elegir el vault: local o servidor |
| `<leader>on` | Normal | Nota nueva |
| `<leader>oo` | Normal | Abrir en la aplicación |
| `<leader>os` | Normal | Buscar en el texto de las notas |
| `<leader>oq` | Normal | Cambiar de nota |
| `<leader>ot` `<leader>oy` `<leader>om` | Normal | Nota de hoy, de ayer o de mañana |
| `<leader>ob` | Normal | Notas que enlazan a esta |
| `<leader>ol` | Normal | Enlaces de la nota |
| `<leader>og` | Normal | Buscar por etiqueta |
| `<leader>oc` | Normal | Cambiar el estado de la casilla |
| `<leader>op` | Normal | Pegar una imagen, solo en un vault local |
| `<leader>oT` | Normal | Insertar una plantilla |
| `<leader>or` | Normal | Renombrar la nota |
| `<leader>oe` | Visual | Extraer a una nota nueva |
| `<leader>ok` | Visual | Enlazar a una nota |
| `<leader>oK` | Visual | Enlazar a una nota nueva |

Nota nueva, buscar, cambiar de nota, diarias y etiquetas usan el vault elegido. El resto, el de la nota abierta. La casilla pasa por los cinco estados de ZenNotes: abierta, en curso, hecha, cancelada y pasada a otra nota.

En una nota, `[[` completa los títulos y `gd` abre el enlace bajo el cursor.

## Bases de datos

Disponibles si SQL está activo en `lua/configs/languages.lua`.

| Atajo | Modo | Descripción |
| --- | --- | --- |
| `<leader>du` | Normal | Abrir la interfaz de bases de datos |
| `<C-Enter>` | Normal, Visual | Ejecutar el archivo o la selección |

## Mensajes y opciones

| Atajo | Modo | Descripción |
| --- | --- | --- |
| `<leader>snl` | Normal | Último mensaje |
| `<leader>sna` | Normal | Todos los mensajes |
| `<leader>snh` | Normal | Historial de notificaciones |
| `<leader>snt` | Normal | Buscar en las notificaciones |
| `<leader>snd` | Normal | Descartar las notificaciones visibles |
| `<leader>us` | Normal | Alternar la ortografía |
| `<leader>uw` | Normal | Alternar el ajuste de línea |
| `<leader>uc` | Normal | Alternar el ocultamiento de sintaxis |
| `<leader>ud` | Normal | Alternar los diagnósticos |
| `<leader>uf` | Normal | Alternar el formato al guardar |
| `<leader>ug` | Normal | Alternar las guías de sangría |
| `<leader>uD` | Normal | Atenuar lo que está fuera del bloque actual |
| `<leader>uT` | Normal | Alternar el resaltado de treesitter |
| `<leader>wK` | Normal | Mostrar todos los atajos |
| `<leader>wk` | Normal | Consultar un atajo |
| `<leader>N` | Normal | Novedades de Neovim |
| `<localleader>p` | Normal | Pegar una imagen del portapapeles |
| `<C-=>` `<C-->` | Normal | Aumentar o reducir la fuente en Neovide |

En Neovide, `<C-S-c>` copia la selección.
