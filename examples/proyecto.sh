# proyecto.sh — plantilla de script de proyecto para docs (docs-cli).
#
# docs lo carga con `source` después de definir sus funciones, así que todo lo
# que se defina aquí sustituye a lo de docs. No hace falta definir nada: un
# proyecto sin script usa los valores por defecto.
#
# Regístralo con:  docs project add <alias> <ruta del sitio> /ruta/a/proyecto.sh
#
# Al cargarse ya están definidas:
#   PROJECT       alias del proyecto
#   SITE_DIR      carpeta del sitio Hugo (la que tiene content/)
#   CLI           cómo se invoca, para los mensajes ("docs --blog" o "blog")
# Y, cuando se ejecuta un comando (no al cargarse):
#   CONTENT       carpeta de los artículos: $SITE_DIR/content[/$SECTION]
#
# Funciones útiles de docs: die, resolve_article, title_of, list_paths,
# slugify, open_editor, article_url.

# ── Versión de docs ────────────────────────────────────────────────────────
# Versión de docs-cli con la que se ha hecho este script. Mientras docs-cli
# sea 0.x vale cualquier 0.3.x desde la 0.3.0, pero no la 0.4 (puede romper).
DOCS_CLI_MIN="0.3.0"
docs_cli_compatible() {  # $1 = versión de docs → falla si no es compatible
    local IFS=.
    local -a have=($1) need=($DOCS_CLI_MIN)
    [[ "${have[0]}" == "${need[0]}" ]] || return 1
    if (( need[0] == 0 )); then
        (( have[1] == need[1] && have[2] >= need[2] ))
    else
        (( have[1] > need[1] || (have[1] == need[1] && have[2] >= need[2]) ))
    fi
}
docs_cli_compatible "$DOCS_CLI_VERSION" \
    || die "$PROJECT necesita docs-cli ${DOCS_CLI_MIN%.*}.x (desde la $DOCS_CLI_MIN) y tienes la $DOCS_CLI_VERSION. Instálala con: curl -fsSL https://raw.githubusercontent.com/K1loWatt/docs-cli/main/get.sh | bash -s -- ${DOCS_CLI_MIN%.*}"

# ── Variables ──────────────────────────────────────────────────────────────
# Subcarpeta de content/ donde van los artículos. Vacía = content/ entero.
# Tiene que existir $SITE_DIR/$CONTENT_ROOT/$SECTION/$INDEX_FILE.
SECTION=""
# EDITOR_CMD="vim"

# Por defecto se siguen las convenciones de Hugo. Con otro generador:
# CONTENT_ROOT="content"     # carpeta del contenido dentro del sitio
# INDEX_FILE="_index.md"     # archivo de cada artículo (p. ej. index.md)
# hook_serve() {             # servidor de 'view' en 127.0.0.1:$1, con exec
#     exec npx @11ty/eleventy --serve --port "$1"
# }

# ── Hooks (todos opcionales) ───────────────────────────────────────────────
# hook_usage            líneas extra para '$CLI help'
# hook_frontmatter RUTA líneas extra para el front matter de 'new'
# hook_body RUTA        texto inicial de un artículo nuevo
# hook_after_new RUTA   avisos tras crear un artículo
# hook_state RUTA       estado corto que se muestra en 'list' (p. ej. borrador)
# hook_rm_info RUTA     avisos antes de pedir la confirmación de 'rm'
# hook_before_rm RUTA   ya confirmado, antes de borrar (die cancela)
# hook_after_rm RUTA    tras borrar
# hook_before_mv ORIGEN DESTINO   antes de mover (die cancela)
# hook_move ORIGEN DESTINO        hace el movimiento (por defecto, mv)
# hook_after_mv ORIGEN DESTINO    tras mover
# hook_serve PUERTO               servidor de 'view' (por defecto, hugo server)
# Las rutas son relativas a $CONTENT.

hook_frontmatter() {
    echo 'draft: true'
}

hook_state() {
    if grep -qE '^draft:[[:space:]]*true' "$CONTENT/$1/$INDEX_FILE"; then
        echo borrador
    fi
}

# ── Comandos ───────────────────────────────────────────────────────────────
# Cualquier función cmd_<nombre> es un comando: '$CLI <nombre> ...'.
# Para cambiar uno de docs, redefine cmd_<nombre> y llama a core_<nombre>.

hook_usage() {
    cat <<HELP
  ready <n|ruta>           quita el borrador de un artículo
HELP
}

cmd_ready() {
    [[ $# -eq 1 ]] || die "uso: $CLI ready <n|ruta>"
    local path
    path="$(resolve_article "$1")" || exit 1
    sed -i -E '0,/^draft:/s/^draft:.*/draft: false/' "$CONTENT/$path/$INDEX_FILE"
    echo "✔ '$path' ya no es borrador"
}

# El primer argumento de un comando que trabaje con un artículo tiene que ser
# el artículo (número o ruta): así 'docs ready 3' sabe de qué proyecto es.
# ('list' no se redefine: lo hace docs con todos los proyectos.)

# cmd_edit() {
#     echo "Editando en $PROJECT"
#     core_edit "$@"
# }
