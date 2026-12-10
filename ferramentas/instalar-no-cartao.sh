#!/bin/bash
# Instala um .rxu direto na ROOTFS do cartão, pelo PC (primeira instalação ou recuperação).
# Usa o próprio rx-update do projeto com --root, então o aparelho fica com o mesmo estado
# (versão, cache e ponto de restauração) de uma instalação feita nele.
# Uso: sudo ferramentas/instalar-no-cartao.sh dist/rx-2026.12.10.rxu [/dev/sdX2]
set -euo pipefail

RXU_ARQ="$(realpath "${1:?informe o arquivo .rxu}")"
PART="${2:-$(blkid -L ROOTFS)}"
PONTO=/mnt/rx6h-rootfs
PROJ="$(cd "$(dirname "$0")/.." && pwd)"

[ "$(id -u)" -eq 0 ] || { echo "Rode com sudo."; exit 1; }
[ "$(lsblk -no LABEL "$PART")" = "ROOTFS" ] || { echo "$PART não é a ROOTFS do cartão, abortando."; exit 1; }
[ "$(lsblk -no TRAN "/dev/$(lsblk -no PKNAME "$PART")")" = "usb" ] || { echo "$PART não está num leitor USB, abortando."; exit 1; }

umount "$PART" 2>/dev/null || true
mkdir -p "$PONTO"
mount -o rw "$PART" "$PONTO"
trap 'sync; umount "$PONTO" && rmdir "$PONTO"' EXIT

[ -f "$PONTO/var/lib/dpkg/status" ] && [ -d "$PONTO/opt/system" ] || { echo "Não parece a ROOTFS do dArkOS, abortando."; exit 1; }

export RX_RAIZ="$PONTO"
export RX_DPKG_OPCOES="--root=$PONTO"
export RX_DPKGQ_OPCOES="--admindir=$PONTO/var/lib/dpkg"
"$PROJ/pacotes/rx-update/usr/local/bin/rx-update" aplicar "$RXU_ARQ"
"$PROJ/pacotes/rx-update/usr/local/bin/rx-update" status
