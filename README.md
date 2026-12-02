# docs-cli (`docs`)

Cliente de bash común para gestionar los artículos de varios sitios web
estáticos locales (una wiki, un blog...). Los artículos son carpetas anidadas
con Markdown e imágenes, se editan con vim y se previsualizan en Firefox.

Cada sitio se registra una vez con un **alias**. Todos los artículos de todos
los sitios se numeran juntos, así que basta con el número para trabajar con
uno; el alias solo hace falta para crear en el primer nivel o configurar:

```bash
docs list                # todos los artículos, con su proyecto
docs list --blog         # solo los del blog (mismos números)
docs --wiki new          # artículo nuevo en la wiki
docs edit 3              # el 3, sea de la wiki o del blog
docs img 3 ~/foto.png
```

Cada proyecto tiene un **script propio** (`.sh`) que docs carga y que añade o
cambia comandos: por ejemplo, el blog añade `publish`.

El generador no está fijado. Por defecto se siguen las convenciones de Hugo
(`content/`, `_index.md`, `hugo server`), pero el script del proyecto puede
cambiarlas para usar otro (ver [Scripts de proyecto](#scripts-de-proyecto)).

Funciona en Linux. Necesita `bash` 4.4 o posterior, `iconv`, `vim` y `firefox`,
además del generador del sitio (con los valores por defecto, `hugo` 0.123 o
posterior).

## Instalación

Se instala una sola vez por usuario, desde una release:

```bash
curl -fsSL https://raw.githubusercontent.com/K1loWatt/docs-cli/main/get.sh | bash
```

`get.sh` descarga el `.tar.gz` de la última release y ejecuta su `install.sh`,
que copia `docs` a `~/.local/bin`. Se le puede pedir una versión: `bash -s --
0.3` instala la última 0.3.x y `bash -s -- 0.3.0`, exactamente esa. Para
actualizar, vuelve a ejecutarlo: no toca los proyectos registrados.

Los instaladores de la wiki y del blog lo hacen solos: si no hay un `docs`
compatible instalado, llaman a `get.sh` con la serie que necesitan; si ya lo
hay, no lo tocan.

Desde una copia del repo también vale `bash install.sh`.

## Proyectos

```bash
docs project add wiki ~/wiki/wiki ~/wiki/scripts/wiki.sh   # alias, sitio, script
docs project add notas ~/notas                             # sin script
docs project list
docs project set wiki dir ~/otra-wiki          # cambia la carpeta del sitio
docs project set wiki script ~/wiki.sh         # cambia el script (- lo quita)
docs project rm notas                          # no borra ningún archivo
```

La configuración se guarda en `~/.config/docs-cli/projects`, una línea por
proyecto: `alias<TAB>carpeta del sitio<TAB>script`.

### Qué proyecto se usa

- **`list`** muestra todos los proyectos; con `--<alias>` (delante o detrás:
  `docs list --blog`) filtra. Los números no cambian al filtrar.
- **Comandos con un artículo** (`edit 3`, `img 3`, `new 3`, `mv 4 2`, `rm 3`,
  `view 3`, `publish 3`...): el proyecto sale del artículo. Con una ruta
  (`linux/redes`), del proyecto que la tenga; si está en varios, hay que indicar
  cuál. Si indicas `--<alias>` y el número es de otro proyecto, avisa.
- **Comandos sin artículo** (`new` en el primer nivel, `edit` o `view` sin
  argumentos, `path`, `help` del proyecto), por orden:
  1. `--<alias>` o `-p <alias>`
  2. la variable `DOCS_PROJECT=<alias>`
  3. la carpeta actual: si estás dentro de la carpeta de un proyecto, o del
     repo git que la contiene (si encajan varios, el más concreto)
  4. si solo hay un proyecto registrado, ese

`mv` no mueve artículos de un proyecto a otro. Los atajos `wiki` y `blog` que
crean los instaladores pasan siempre su alias: `blog list` es `docs list --blog`.

## Uso

```bash
docs list                      # árbol numerado de todos los proyectos
docs list --wiki               # solo la wiki
docs --wiki new                # artículo en el primer nivel de la wiki
docs new 3                     # artículo dentro del número 3
docs new linux/redes           # artículo dentro de linux/redes
docs edit 3                    # abre vim
docs --wiki edit /             # la portada de la wiki
docs img 3 ~/foto.png          # copia la imagen, la renombra y muestra su Markdown
docs mv 4 2                    # mete el 4 dentro del 2 (mismo proyecto)
docs mv 4 /                    # lo saca al primer nivel de su proyecto
docs rm 3                      # borra el artículo y los que tiene dentro
docs view 3                    # levanta el servidor local y abre Firefox
docs --wiki help               # ayuda, con los comandos propios del proyecto
```

```text
$ docs list
wiki
  1  Linux
  2  ├── Redes
  3  │   ├── DNS
  9  │   └── Rutas
  8  └── Firewall
  5  Docker

blog
  4  Lenovo V15 G5  publicado
  7  └── Batería    borrador
  6  Mi setup       borrador
```

Los artículos se agrupan por proyecto y se muestran en árbol; el estado (si el
proyecto lo da, como el blog) va a la derecha. Los números siguen la fecha de
creación, de todos los proyectos juntos, y los artículos del mismo nivel van
en ese orden. Así los números no cambian al crear o mover artículos, pero sí
pueden cambiar al borrar.

## Cómo se guardan los artículos

Todos los artículos tienen la misma forma, estén en el nivel que estén. Van en
`content/` o, si el script del proyecto define `SECTION`, en
`content/<SECTION>/` (el blog usa `content/blog/`):

```text
content/
├── _index.md              primer nivel (portada o página de la sección)
└── linux/
    ├── _index.md          artículo «linux»
    ├── images/            sus imágenes
    └── redes/
        ├── _index.md      artículo «linux/redes»
        └── images/
```

Con Hugo tiene que ser `_index.md` y no `index.md`: una carpeta con `index.md`
no puede contener otras páginas. Para que Hugo publique las imágenes de cada
carpeta, el tema necesita un `render-image` que las busque en los recursos de
la página (`.Page.Resources.Get .Destination`).

- **Imágenes:** `![Esquema](images/esquema.png)`
- **Enlaces entre artículos:** usa la ruta completa, como `[Redes](/linux/redes/)`.
  `mv` no actualiza los enlaces que apuntan al artículo movido.

## Scripts de proyecto

El script es un archivo de bash que docs carga con `source` después de definir
sus funciones, así que lo que defina sustituye a lo de docs, como en una clase
hija:

- **Variables:** `SECTION`, `CONTENT_ROOT` (`content`), `INDEX_FILE`
  (`_index.md`) y `EDITOR_CMD` (`vim`).
- **Hooks:** `hook_frontmatter`, `hook_body`, `hook_after_new`, `hook_state`
  (estado en `list`), `hook_usage`, `hook_rm_info`, `hook_before_rm`,
  `hook_after_rm`, `hook_before_mv`, `hook_move`, `hook_after_mv` y
  `hook_serve` (servidor de `view`; por defecto, `hugo server`).
- **Comandos:** cualquier función `cmd_<nombre>` es un comando. Para cambiar
  uno de docs, redefine `cmd_<nombre>` y llama a `core_<nombre>`.

El primer argumento de un comando propio que trabaje con un artículo tiene que
ser el artículo (número o ruta): así docs sabe de qué proyecto es. `list` lo
hace siempre docs con todos los proyectos (cada uno aporta su estado con
`hook_state`), así que no se redefine.

Al cargarse ya tiene `PROJECT`, `SITE_DIR` y `CLI` (cómo se invoca, para los
mensajes); al ejecutar un comando, también `CONTENT`. Puede usar las funciones
de docs: `die`, `resolve_article`, `title_of`, `list_paths`, `slugify`,
`open_editor`, `article_url`.

### Versiones compatibles

Un script de proyecto depende de las funciones y los hooks de docs, así que
tiene que comprobar que la versión instalada (`DOCS_CLI_VERSION`) es
compatible. Mientras docs-cli sea 0.x, un cambio de la versión menor puede
romper cosas: un script hecho para la 0.3.0 funciona con cualquier 0.3.x
posterior, pero no con la 0.4. La plantilla trae la comprobación.

[`examples/proyecto.sh`](examples/proyecto.sh) es una plantilla comentada.
Los scripts reales son `scripts/wiki.sh` (repo de la wiki) y `scripts/blog.sh`
(repo del blog, con borradores y `publish` por git).

### Atajos

Un atajo es un script de una línea; la variable `DOCS_NAME` hace que la ayuda y
los mensajes digan `wiki` en vez de `docs --wiki`:

```sh
#!/bin/sh
DOCS_NAME=wiki exec ~/.local/bin/docs --wiki "$@"
```

Los instaladores de la wiki y del blog crean `wiki` y `blog` así.

## Desarrollo y releases

```bash
tests/test.sh    # tests, en una carpeta temporal
./build.sh       # tests y dist/docs-cli-<versión>.tar.gz
```

Para publicar una versión:

1. Cambia `DOCS_CLI_VERSION` en `bin/docs` y añade su apartado en
   `CHANGELOG.md` (`## [x.y.z] - fecha`).
2. Haz commit, crea el tag con esa versión y súbelo:

   ```bash
   git tag -a v0.3.0 -m "docs-cli 0.3.0"
   git push origin main v0.3.0
   ```

GitHub Actions comprueba que el tag coincide con la versión, pasa los tests y
publica la release con el `.tar.gz` y las notas del `CHANGELOG.md`.

Desde ese momento, `get.sh` la instala. Si la versión rompe la
compatibilidad (en 0.x, una versión menor nueva), actualiza también la
versión mínima de los scripts de proyecto (`DOCS_CLI_MIN` en `wiki.sh` y
`blog.sh`) y sus instaladores.
