# docs-cli (`docs`)

Cliente de bash común para gestionar los artículos de varios sitios web
estáticos locales (una wiki, un blog...). Los artículos son carpetas anidadas
con Markdown e imágenes, se editan con vim y se previsualizan en Firefox.

Cada sitio se registra una vez con un **alias** y se elige con `--<alias>`:

```bash
docs --wiki list
docs --blog new 3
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

Lo normal es usarlo como **submódulo de git** dentro de cada proyecto (la wiki
y el blog lo tienen en `docs-cli/`), de modo que cada uno fija la versión que
usa. El instalador de cada proyecto instala `docs` y registra el proyecto.

```bash
git submodule add <url de docs-cli> docs-cli
git submodule update --init          # al clonar un proyecto que ya lo tiene
```

También se puede instalar suelto:

```bash
bash install.sh
```

Copia `bin/docs` a `~/.local/bin`. Para actualizar, vuelve a ejecutarlo: no
toca los proyectos registrados.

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

Por orden:

1. `--<alias>` o `-p <alias>`: `docs --blog list`
2. la variable `DOCS_PROJECT=<alias>`
3. la carpeta actual: si estás dentro de la carpeta de un proyecto, o del repo
   git que la contiene, se usa ese (si encajan varios, el más concreto)
4. si solo hay un proyecto registrado, ese

Así, dentro del repo del blog basta con `docs list`. Los atajos `wiki` y `blog`
que crean los instaladores pasan siempre su alias.

## Uso

```bash
docs --wiki new                     # artículo en el primer nivel
docs --wiki new 3                   # artículo dentro del número 3
docs --wiki new linux/redes         # artículo dentro de linux/redes
docs --wiki list                    # árbol numerado
docs --wiki edit 3                  # abre vim (el primer nivel es «/»)
docs --wiki img 3 ~/foto.png        # copia la imagen, la renombra y muestra su Markdown
docs --wiki mv 4 2                  # mete el 4 dentro del 2 (/ = primer nivel)
docs --wiki rm 3                    # borra el artículo y los que tiene dentro
docs --wiki preview                 # levanta el servidor local y abre Firefox
docs --wiki help                    # ayuda, con los comandos propios del proyecto
```

Los números siguen la fecha de creación, así que no cambian al crear o mover
artículos, pero sí pueden cambiar al borrar.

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
  `hook_serve` (servidor de `preview`; por defecto, `hugo server`).
- **Comandos:** cualquier función `cmd_<nombre>` es un comando. Para cambiar
  uno de docs, redefine `cmd_<nombre>` y llama a `core_<nombre>`.

Al cargarse ya tiene `PROJECT`, `SITE_DIR` y `CLI` (cómo se invoca, para los
mensajes); al ejecutar un comando, también `CONTENT`. Puede usar las funciones
de docs: `die`, `resolve_article`, `title_of`, `list_paths`, `slugify`,
`open_editor`, `article_url`.

[`examples/proyecto.sh`](examples/proyecto.sh) es una plantilla comentada.
Los scripts reales son `scripts/wiki.sh` (repo de la wiki) y `scripts/blog.sh`
(repo del blog, con borradores y `publish` por git).

### Atajos

Un atajo es un script de una línea; la variable `DOCS_NAME` hace que la ayuda y
los mensajes digan `wiki` en vez de `docs --wiki`:

```sh
#!/bin/sh
DOCS_NAME=wiki exec ~/wiki/docs-cli/bin/docs --wiki "$@"
```

Los instaladores de la wiki y del blog crean `wiki` y `blog` así, apuntando al
`docs` de su propio submódulo.

## Desarrollo

```bash
tests/test.sh    # tests, en una carpeta temporal
```
