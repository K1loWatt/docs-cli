#!/usr/bin/env bash
# Instala docs-cli desde una release de GitHub, sin clonar el repo:
#
#   curl -fsSL https://raw.githubusercontent.com/K1loWatt/docs-cli/main/get.sh | bash
#   curl -fsSL .../get.sh | bash -s -- 0.3      # la última 0.3.x
#   curl -fsSL .../get.sh | bash -s -- 0.3.0    # exactamente la 0.3.0
#
# Descarga docs-cli-<versión>.tar.gz de la release y ejecuta su install.sh,
# que copia `docs` a ~/.local/bin. No toca los proyectos registrados.
# Necesita curl y tar.
#
# Variables (para pruebas o forks):
#   DOCS_CLI_REPO          usuario/repo en GitHub (K1loWatt/docs-cli)
#   DOCS_CLI_RELEASES_URL  JSON con la lista de releases (API de GitHub)
#   DOCS_CLI_DOWNLOAD_URL  base de las descargas; se le añade
#                          /v<versión>/docs-cli-<versión>.tar.gz
set -euo pipefail

REPO="${DOCS_CLI_REPO:-K1loWatt/docs-cli}"
RELEASES_URL="${DOCS_CLI_RELEASES_URL:-https://api.github.com/repos/$REPO/releases?per_page=100}"
DOWNLOAD_URL="${DOCS_CLI_DOWNLOAD_URL:-https://github.com/$REPO/releases/download}"

ok()  { printf '\033[1;32m✔\033[0m  %s\n' "$*"; }
die() { printf '\033[1;31m✘\033[0m  %s\n' "$*" >&2; exit 1; }

wanted="${1:-}"
[[ -z "$wanted" || "$wanted" =~ ^[0-9]+(\.[0-9]+){0,2}$ ]] \
    || die "versión no válida: '$wanted' (usa 0.3, 0.3.0 o nada para la última)"
for program in curl tar; do
    command -v "$program" >/dev/null 2>&1 || die "falta $program"
done

# Versiones publicadas (sin borradores ni prereleases), de menor a mayor.
# Sin jq: cada release del JSON tiene su "tag_name" antes que "prerelease".
releases="$(curl -fsSL "$RELEASES_URL")" \
    || die "no se pudo leer la lista de releases ($RELEASES_URL)"
versions="$(tr -d '\n' <<< "$releases" \
    | grep -oE '"tag_name": *"v[0-9]+\.[0-9]+\.[0-9]+"[^}]*"draft": *false[^}]*"prerelease": *false' \
    | sed -E 's/^"tag_name": *"v([^"]+)".*/\1/' | sort -uV)" || true
[[ -n "$versions" ]] || die "no hay ninguna release publicada en $REPO"

if [[ -z "$wanted" ]]; then
    version="$(tail -n 1 <<< "$versions")"
else
    # 0.3 → la última 0.3.x; 0.3.0 → esa misma
    version="$(grep -E "^${wanted//./\\.}(\.|$)" <<< "$versions" | tail -n 1)" || true
    [[ -n "$version" ]] || die "no hay ninguna release $wanted de docs-cli (hay: $(tr '\n' ' ' <<< "$versions"))"
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
name="docs-cli-$version"
echo "Descargando $name..."
curl -fsSL -o "$tmp/$name.tar.gz" "$DOWNLOAD_URL/v$version/$name.tar.gz" \
    || die "no se pudo descargar $DOWNLOAD_URL/v$version/$name.tar.gz"
tar -xzf "$tmp/$name.tar.gz" -C "$tmp"
[[ -f "$tmp/$name/install.sh" ]] || die "la release $version no trae install.sh"
bash "$tmp/$name/install.sh"
