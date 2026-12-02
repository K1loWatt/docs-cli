#!/usr/bin/env bash
# Prueba docs en una carpeta temporal, sin tocar la configuración real.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCS="$ROOT/bin/docs"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

export HOME="$TMP/home" XDG_CONFIG_HOME="$TMP/config"
unset DOCS_PROJECT DOCS_NAME
mkdir -p "$HOME" "$TMP/bin"
# vim simulado: apunta dónde y con qué archivo se abre
printf '#!/bin/sh\necho "$PWD $*" >> "%s/vim.log"\n' "$TMP" > "$TMP/bin/vim"
chmod +x "$TMP/bin/vim"
export PATH="$TMP/bin:$PATH"
CONF="$XDG_CONFIG_HOME/docs-cli/projects"

failed=0
check() {  # $1 = descripción, resto = comando que tiene que funcionar
    local name="$1"; shift
    if "$@"; then echo "  ok    $name"; else echo "  FALLO $name"; failed=1; fi
}
# $1 = lo que se escribe en las preguntas, resto = argumentos de docs
docs() { local input="$1"; shift; printf '%b' "$input" | "$DOCS" "$@" 2>&1; }
fails() { ! docs "$@" >/dev/null; }
has() { grep -qF -- "$2" <<< "$1"; }
fails_grep() { ! grep -q -- "$1" "$2"; }

# Sitio tipo wiki: artículos en content/
W="$TMP/mi wiki"
C="$W/content"
mkdir -p "$C" "$W/layouts/_default/_markup"
printf -- '---\ntitle: "Portada"\n---\n' > "$C/_index.md"
printf 'title = "t"\n' > "$W/hugo.toml"
echo '{{ .Content }}' > "$W/layouts/_default/list.html"
echo '{{ .Content }}' > "$W/layouts/_default/single.html"
echo '{{ with .Page.Resources.Get .Destination }}<img src="{{ .RelPermalink }}">{{ end }}' \
    > "$W/layouts/_default/_markup/render-image.html"

# Sitio tipo blog: artículos en content/blog, con script de proyecto
B="$TMP/blog"
mkdir -p "$B/content/blog"
printf -- '---\ntitle: "Blog"\n---\n' > "$B/content/blog/_index.md"
cat > "$TMP/blog.sh" <<'SH'
SECTION="blog"
LOADED_AT_TOP_LEVEL=1
hook_frontmatter() { echo 'draft: true'; }
hook_state() { grep -q '^draft: true' "$CONTENT/$1/_index.md" && echo borrador || echo publicado; }
hook_usage() { echo "  hola                     saluda"; }
cmd_hola() { echo "hola desde $PROJECT ($CLI) en $CONTENT"; }
cmd_list() { echo "LISTA"; core_list "$@"; }
hook_before_rm() { [[ "$1" != protegido ]] || die "protegido"; }
hook_after_mv() { echo "MOVIDO $1 → $2"; }
cmd_global() { echo "${LOADED_AT_TOP_LEVEL:-no}"; }
SH

echo "Proyectos"
check "sin proyectos avisa"             has "$(docs '' list)" "no hay proyectos"
check "alias no válido"                 fails '' project add Wiki "$W"
check "alias reservado"                 fails '' project add help "$W"
check "carpeta que no existe"           fails '' project add x "$TMP/no-existe"
check "script que no existe"            fails '' project add x "$W" "$TMP/no.sh"
echo 'if' > "$TMP/roto.sh"
check "script con errores"              fails '' project add x "$W" "$TMP/roto.sh"
docs '' project add wiki "$W" >/dev/null
check "add guarda la ruta absoluta"     grep -qF "wiki	$W	" "$CONF"
check "con un proyecto no hace falta alias" has "$(docs '' path)" "$W"
check "add no sobrescribe"              fails '' project add wiki "$B"
(cd "$TMP" && docs '' project add blog ./blog blog.sh >/dev/null)
check "add con rutas relativas"         grep -qF "blog	$B	$TMP/blog.sh" "$CONF"
check "con dos proyectos pide alias"    has "$(cd "$TMP" && docs '' list)" "indica el proyecto: --wiki --blog"
check "dentro del sitio lo detecta"     test "$(cd "$B/content/blog" && docs '' path)" = "$B"
check "el más concreto gana"            test "$(cd "$W/content" && docs '' path)" = "$W"
check "--alias manda sobre la carpeta"  test "$(cd "$B" && docs '' --wiki path)" = "$W"
check "DOCS_PROJECT manda sobre la carpeta" test "$(cd "$B" && DOCS_PROJECT=wiki "$DOCS" path)" = "$W"
GR="$TMP/repo-git"; mkdir -p "$GR/sitio/content" "$GR/scripts"; git init -q "$GR"
printf -- '---\ntitle: "x"\n---\n' > "$GR/sitio/content/_index.md"
docs '' project add enrepo "$GR/sitio" >/dev/null
check "dentro del repo git del sitio"   test "$(cd "$GR/scripts" && docs '' path)" = "$GR/sitio"
docs '' project rm enrepo >/dev/null
check "--wiki elige el sitio"           test "$(docs '' --wiki path)" = "$W"
check "-p elige el sitio"               test "$(docs '' -p blog path)" = "$B"
check "DOCS_PROJECT elige el sitio"     test "$(DOCS_PROJECT=blog "$DOCS" path)" = "$B"
check "alias que no existe"             fails '' --nada list
check "project list"                    has "$(docs '' project list)" "--blog         $B"
docs '' project set blog script - >/dev/null
check "set script - quita el script"    grep -qF "blog	$B	" "$CONF"
check "sin script, usa content/"        fails '' --blog list
cat > "$TMP/otro-gen.sh" <<'SH'
CONTENT_ROOT="src"
INDEX_FILE="index.md"
SH
mkdir -p "$TMP/gen/src"; printf -- '---\ntitle: "x"\n---\n' > "$TMP/gen/src/index.md"
docs '' project add gen "$TMP/gen" "$TMP/otro-gen.sh" >/dev/null
docs 'Hola\nn\n' --gen new >/dev/null
check "CONTENT_ROOT e INDEX_FILE"       test -f "$TMP/gen/src/hola/index.md"
check "list con INDEX_FILE"             has "$(docs '' --gen list)" "Hola  (hola)"
docs '' project rm gen >/dev/null
docs '' project set blog script "$TMP/blog.sh" >/dev/null
mkdir -p "$TMP/otro/content"
docs '' project add otro "$TMP/otro" >/dev/null
docs '' project rm otro >/dev/null
check "project rm"                      fails_grep "otro" "$CONF"
check "rm no borra archivos"            test -d "$TMP/otro/content"
docs '' project add -f borrado "$TMP/otro" >/dev/null; rm -rf "$TMP/otro"
check "avisa si falta la carpeta"       has "$(docs '' --borrado list)" "no existe la carpeta"
docs '' project rm borrado >/dev/null

echo "Script de proyecto"
check "comando propio"                  test "$(docs '' --blog hola)" = "hola desde blog (docs --blog) en $B/content/blog"
check "se carga fuera de funciones"     test "$(docs '' --blog global)" = "1"
check "redefinir y llamar a core_"      has "$(docs '' --blog list)" "LISTA"
check "help incluye sus comandos"       has "$(docs '' --blog help)" "hola                     saluda"
check "DOCS_NAME cambia los mensajes"   has "$(DOCS_NAME=blog "$DOCS" --blog new no-existe 2>&1)" "mira 'blog list'"
check "comando desconocido"             has "$(docs '' --blog nada)" "comando desconocido"
check "wiki no tiene comandos del blog" fails '' --wiki hola

echo "Artículos (wiki)"
docs 'Linux\nn\n' --wiki new >/dev/null
LC_ALL=C docs 'Configuración de red\nn\n' --wiki new linux >/dev/null
docs 'DNS\nn\n' --wiki new linux/configuracion-de-red >/dev/null
docs 'Linux X\nn\n' --wiki new / >/dev/null
check "crea en el primer nivel"         test -d "$C/linux/images"
check "anida y quita acentos"           test -d "$C/linux/configuracion-de-red/dns/images"
check "no sobrescribe"                  fails 'Linux\nn\n' --wiki new
check "images está reservado"           fails 'Images\nn\n' --wiki new linux
check "el padre tiene que existir"      fails 'X\nn\n' --wiki new no-existe

# Fechas fijas: los artículos creados en el mismo segundo empatarían
day=1
for a in linux linux/configuracion-de-red linux/configuracion-de-red/dns linux-x; do
    sed -i "s/^date:.*/date: 2026-01-0$day/" "$C/$a/_index.md"
    day=$((day + 1))
done
check "list: árbol con números por fecha" test "$(docs '' --wiki list)" = \
"  1  Linux  (linux)
  2      Configuración de red  (linux/configuracion-de-red)
  3          DNS  (linux/configuracion-de-red/dns)
  4  Linux X  (linux-x)"

docs 'TCP\\IP: "guía"\nn\n' --wiki new 4 >/dev/null
check "títulos con comillas y barras"   has "$(docs '' --wiki list)" 'TCP\IP: "guía"  (linux-x/tcp-ip-guia)'

: > "$TMP/vim.log"
docs '' --wiki edit 3; docs '' --wiki edit /; docs '' --wiki edit
check "edit abre vim"                   test "$(cat "$TMP/vim.log")" = \
"$C ./linux/configuracion-de-red/dns/_index.md
$C ./_index.md
$C "

echo x > "$TMP/Mi Foto.JPEG"
out="$(docs '\n' --wiki img 2 "$TMP/Mi Foto.JPEG")"
check "img muestra el markdown"         has "$out" '![mi-foto](images/mi-foto.jpg)'
check "img copia en el artículo"        test -f "$C/linux/configuracion-de-red/images/mi-foto.jpg"
docs 'Portada.png\n' --wiki img / "$TMP/Mi Foto.JPEG" >/dev/null
check "img funciona en el primer nivel" test -f "$C/images/portada-png.jpg"
check "img no se cuelga con Ctrl+D"     fails '' --wiki img 2 "$TMP/Mi Foto.JPEG"
check "img rechaza otros archivos"      fails '\n' --wiki img 2 "$TMP/vim.log"
check "img rechaza carpetas"            fails '\n' --wiki img 2 "$TMP"

check "mv no mete en sí mismo"          fails '' --wiki mv 1 1
check "mv no mete en un hijo"           fails '' --wiki mv 1 3
check "mv no mueve el primer nivel"     fails '' --wiki mv / 1
check "mv detecta que ya está ahí"      fails '' --wiki mv 1 /
docs '' --wiki mv 2 4 >/dev/null
check "mv conserva hijos e imágenes"    test -d "$C/linux-x/configuracion-de-red/dns" \
                                          -a -f "$C/linux-x/configuracion-de-red/images/mi-foto.jpg"
check "mv no cambia los números"        has "$(docs '' --wiki list)" "  2      Configuración de red"
docs '' --wiki mv 2 / >/dev/null
check "mv lleva al primer nivel"        test -d "$C/configuracion-de-red/dns"

if command -v hugo >/dev/null 2>&1; then
    printf '\n![Foto](images/mi-foto.jpg)\n' >> "$C/configuracion-de-red/_index.md"
    hugo --source "$W" --destination "$TMP/web" >"$TMP/hugo.log" 2>&1 || cat "$TMP/hugo.log"
    check "hugo genera los anidados"    test -f "$TMP/web/configuracion-de-red/dns/index.html"
    check "hugo publica las imágenes"   test -f "$TMP/web/configuracion-de-red/images/mi-foto.jpg"
else
    echo "  (hugo no está instalado: no se prueba la web)"
fi

mkdir -p "$W/fuera" && cp "$C/_index.md" "$W/fuera/"
check "rm no sale de content"           fails '../fuera\n' --wiki rm ../fuera
check "rm no sale con un rodeo"         fails 'linux/../../fuera\n' --wiki rm linux/../../fuera
check "rm no borra el primer nivel"     fails '\n' --wiki rm /
check "rm rechaza un artículo vacío"    fails '\n' --wiki rm ''
out="$(docs 'no\n' --wiki rm 2)"
check "rm avisa de los anidados"        has "$out" "- configuracion-de-red/dns"
check "rm cancela sin confirmación"     test -d "$C/configuracion-de-red/dns" -a -d "$W/fuera"
docs 'configuracion-de-red\n' --wiki rm 2 >/dev/null
check "rm borra al confirmar"           test ! -e "$C/configuracion-de-red"

echo "Artículos en una sección (blog)"
P="$B/content/blog"
docs 'Serie\nn\n' --blog new >/dev/null
docs 'Capítulo 1\nn\n' --blog new serie >/dev/null
check "new en la sección"               test -f "$P/serie/capitulo-1/_index.md" -a -d "$P/serie/capitulo-1/images"
check "hook_frontmatter"                grep -q '^draft: true' "$P/serie/_index.md"
sed -i 's/^draft: true/draft: false/' "$P/serie/_index.md"
check "hook_state en list"              test "$(docs '' --blog list | tail -n +2)" = \
"  1  publicado  Serie  (serie)
  2  borrador       Capítulo 1  (serie/capitulo-1)"
docs 'Protegido\nn\n' --blog new >/dev/null
check "hook_before_rm puede cancelar"   fails 'protegido\n' --blog rm protegido
check "y no se borra nada"              test -d "$P/protegido"
check "hook_after_mv"                   has "$(docs '' --blog mv serie/capitulo-1 /)" "MOVIDO serie/capitulo-1 → capitulo-1"
: > "$TMP/vim.log"
docs '' --blog edit /
check "edit / abre la sección"          test "$(cat "$TMP/vim.log")" = "$P ./_index.md"

(( failed == 0 )) && echo "Todo correcto"
exit "$failed"
