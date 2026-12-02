# Cambios

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/).
Las versiones siguen [SemVer](https://semver.org/lang/es/); mientras sea 0.x,
un cambio de la versión menor puede cambiar cómo se usa el comando.

## [0.3.0] - 2026-12-02

### Cambiado
- `preview` pasa a llamarse `view` (`docs view 3`, `blog view`). Sigue
  mostrando los borradores y los artículos con fecha futura.

### Añadido
- `get.sh`: instala docs-cli desde una release, sin clonar el repo
  (`curl -fsSL .../get.sh | bash`). Acepta una versión (`0.3.0`) o una serie
  (`0.3`, la última 0.3.x).
- La plantilla de script de proyecto comprueba que la versión de docs es
  compatible.

## [0.2.0] - 2026-12-02

### Cambiado
- Los artículos de todos los proyectos se numeran juntos, por fecha de
  creación. Con un número ya no hace falta indicar el proyecto:
  `docs edit 3`, `docs img 3 foto.png`, `docs new 3`, `docs mv 4 2`,
  `docs rm 3`, `docs preview 3` y los comandos propios de cada proyecto (como
  `publish` en el blog) lo sacan del artículo.
- `docs list` muestra los artículos de todos los proyectos, agrupados por
  proyecto y en árbol con ramas (`├──`, `└──`); los del mismo nivel van por
  número y el estado (si el proyecto lo da) a la derecha.
  `docs list --<alias>` filtra sin cambiar los números.
- `--<alias>` solo hace falta cuando no hay artículo del que sacar el proyecto
  (`new` en el primer nivel, `path`, `help` del proyecto...). Las opciones
  también valen detrás del comando: `docs list --blog`.
- `list` ya no se puede redefinir en los scripts de proyecto: lo hace docs con
  todos los proyectos (cada uno aporta su estado con `hook_state`).

### Añadido
- Si una ruta (`linux/redes`) existe en varios proyectos, `docs` pide cuál.
- Aviso si se indica `--<alias>` con un número de otro proyecto.

## [0.1.0] - 2026-12-02

Primera versión (no se publicó como release).

### Añadido
- Comando `docs` con `new`, `edit`, `img`, `mv`, `rm`, `list`, `preview` y
  `path` para artículos anidados: carpetas con `_index.md`, `images/` y sus
  artículos hijos.
- Proyectos con alias en `~/.config/docs-cli/projects`:
  `docs project add|set|rm|list`.
- Elección del proyecto con `--<alias>`, `-p`, `DOCS_PROJECT`, la carpeta
  actual o, si solo hay uno, ese.
- Scripts de proyecto que se cargan con `source` y redefinen variables
  (`SECTION`, `CONTENT_ROOT`, `INDEX_FILE`, `EDITOR_CMD`), hooks y comandos.
- `hook_serve` para usar otro generador en `preview` (por defecto, Hugo).

[0.2.0]: https://github.com/K1loWatt/docs-cli/releases/tag/v0.2.0
[0.1.0]: https://github.com/K1loWatt/docs-cli/commit/24cadd7
