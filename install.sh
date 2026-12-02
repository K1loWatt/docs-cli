#!/usr/bin/env bash
# Instala el comando `docs` en ~/.local/bin (vuelve a ejecutarlo para
# actualizar). No toca los proyectos ya registrados.
#
# Uso:  bash install.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCAL_BIN="$HOME/.local/bin"

ok()   { printf '\033[1;32m✔\033[0m  %s\n' "$*"; }
warn() { printf '\033[1;33m!\033[0m  %s\n' "$*"; }

mkdir -p "$LOCAL_BIN"
install -m 755 "$ROOT/bin/docs" "$LOCAL_BIN/docs"
ok "docs $("$LOCAL_BIN/docs" version) instalado en $LOCAL_BIN/docs"

for program in vim hugo firefox iconv; do
    command -v "$program" >/dev/null 2>&1 || warn "$program no está instalado"
done
case ":$PATH:" in
    *":$LOCAL_BIN:"*) ;;
    *) warn "Añade esto a tu ~/.bashrc:  export PATH=\"$LOCAL_BIN:\$PATH\"" ;;
esac
echo "   Registra un sitio:  docs project add <alias> <ruta del sitio> [script.sh]"
echo "   Ayuda:              docs help"
