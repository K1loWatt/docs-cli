#!/usr/bin/env bash
# Comprueba los scripts, pasa los tests y genera dist/docs-cli-<versión>.tar.gz.
# Lo usa también la pipeline de release (.github/workflows/release.yml).
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

echo "==> Comprobando los scripts"
for script in build.sh install.sh get.sh bin/docs tests/*.sh examples/*.sh; do
    bash -n "$script"
done

echo "==> Pasando los tests"
tests/test.sh

NAME="docs-cli-$(bin/docs version)"
echo "==> Creando dist/$NAME.tar.gz"
rm -rf dist
mkdir -p "dist/$NAME"
cp -r bin examples install.sh README.md CHANGELOG.md "dist/$NAME/"
tar -czf "dist/$NAME.tar.gz" --owner=0 --group=0 --numeric-owner -C dist "$NAME"
rm -rf "dist/${NAME:?}"

ls -lh dist
