#!/bin/bash
# Gera dist/rx-<versao>.rxu com todos os pacotes de pacotes/*.
# Uso: ferramentas/gerar-atualizacao.sh 2026.12.10  (todos os pacotes recebem essa versão)
set -euo pipefail

VERSAO="${1:?informe a versão, ex.: 2026.12.10}"
[[ "$VERSAO" =~ ^[0-9]{4}\.[0-9]{2}\.[0-9]{2}(\.[0-9]+)?$ ]] || { echo "versão deve ser AAAA.MM.DD[.N]"; exit 1; }

RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
PACOTES="${RX_PACOTES:-$RAIZ/pacotes}"
SAIDA="${RX_DIST:-$RAIZ/dist}"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/rxu/pacotes" "$SAIDA"

for src in "$PACOTES"/*/; do
    nome=$(basename "$src")
    cp -a "$src" "$TMP/$nome"
    sed -i "s/^Version:.*/Version: $VERSAO/" "$TMP/$nome/DEBIAN/control"
    chmod -R go-w "$TMP/$nome"          # pastas e arquivos: nada gravável por grupo/outros (umask 002 do PC)
    chmod 755 "$TMP/$nome/DEBIAN"
    dpkg-deb --root-owner-group -Zxz --build "$TMP/$nome" "$TMP/rxu/pacotes/" >/dev/null
done

printf 'formato=1\nversao=%s\ndata=%s\n' "$VERSAO" "$(date -Iseconds)" > "$TMP/rxu/manifesto"
(cd "$TMP/rxu" && sha256sum manifesto pacotes/*.deb > SHA256SUMS)
# Assinatura: o aparelho só aceita o .rxu se o SHA256SUMS foi assinado com esta chave.
GNUPGHOME="${RX_GNUPGHOME:-$HOME/.rx6h-chave}" gpg --batch --quiet --yes --detach-sign \
    -o "$TMP/rxu/SHA256SUMS.sig" "$TMP/rxu/SHA256SUMS"
tar -cf "$SAIDA/rx-$VERSAO.rxu" -C "$TMP/rxu" manifesto SHA256SUMS SHA256SUMS.sig pacotes
echo "Gerado: $SAIDA/rx-$VERSAO.rxu"
