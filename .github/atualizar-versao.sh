#!/bin/bash
#
# Põe no instalador a versão e os SHA-256 que o CNJ publica hoje. Se nada mudou, o arquivo
# fica igual. Roda pelo workflow vigia.yml, mas também funciona no Mac.

set -euo pipefail
cd "$(dirname "$0")/.."

GUIA="https://pjeoffice.trf3.jus.br/pjeoffice-pro/docs/userguide.html"
ORIGEM="https://pje-office.pje.jus.br/pro"

baixar() { curl -fsSL --proto "=https" --retry 5 --retry-delay 10 --max-time 600 "$1"; }

pagina=$(baixar "$GUIA")
versao=$(grep -oE 'pjeoffice-pro-v[0-9][0-9.]*u-mac_a64\.dmg' <<< "$pagina" |
    sed -E 's/^pjeoffice-pro-v(.*)-mac_a64\.dmg$/\1/' | sort -u)
[[ "$versao" =~ ^[0-9][0-9.]*u$ ]] || { echo "Não identifiquei uma versão única no guia: '$versao'"; exit 1; }

a64=$(baixar "$ORIGEM/pjeoffice-pro-v$versao-mac_a64.dmg" | shasum -a 256 | cut -d' ' -f1)
x64=$(baixar "$ORIGEM/pjeoffice-pro-v$versao-mac_x64.dmg" | shasum -a 256 | cut -d' ' -f1)

perl -pi -e "s/^VERSAO=.*/VERSAO=\"$versao\"/; s/^SHA_a64=.*/SHA_a64=\"$a64\"/; s/^SHA_x64=.*/SHA_x64=\"$x64\"/" \
    instalar-pjeoffice.sh
echo "$versao"
