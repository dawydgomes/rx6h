#!/bin/bash
# Testa o rx-update numa raiz falsa, com o dpkg de verdade (via fakeroot).
# Uso: testes/testar-rx-update.sh
set -uo pipefail

PROJ="$(cd "$(dirname "$0")/.." && pwd)"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
R="$T/raiz"
mkdir -p "$R"/var/lib/dpkg/{info,updates,triggers} "$R/roms/update" "$T/dist"
touch "$R"/var/lib/dpkg/{status,available}

export RX_RAIZ="$R"
export RX_DPKG_OPCOES="--root=$R --force-not-root --force-bad-path --log=$T/dpkg.log"
export RX_DPKGQ_OPCOES="--admindir=$R/var/lib/dpkg"
export RX_DIST="$T/dist"
RXU() { fakeroot "$PROJ/pacotes/rx-update/usr/local/bin/rx-update" "$@"; }

falhas=0
ok()    { echo "  ok    $1"; }
falha() { echo "  FALHA $1"; falhas=$((falhas+1)); }
checa() { local d="$1"; shift; if eval "$*"; then ok "$d"; else falha "$d"; fi; }  # condição avaliada inteira

# Pacotes de teste: o rx-update real + um rx-teste que grava a própria versão num arquivo.
gerar() { # gerar <versao> [extra: conflito|estranho]
    local P="$T/pacotes-$1"; rm -rf "$P"; mkdir -p "$P"
    cp -a "$PROJ/pacotes/rx-update" "$P/"
    mkdir -p "$P/rx-teste/DEBIAN" "$P/rx-teste/opt/rx"
    printf 'Package: rx-teste\nVersion: 0\nArchitecture: all\nMaintainer: t\nDescription: t\n' > "$P/rx-teste/DEBIAN/control"
    echo "$1" > "$P/rx-teste/opt/rx/versao-tema"
    case "${2:-}" in
      conflito) # outro pacote tenta gravar um arquivo do rx-teste: o dpkg recusa no meio da instalação
        mkdir -p "$P/rx-zz/DEBIAN" "$P/rx-zz/opt/rx"
        printf 'Package: rx-zz\nVersion: 0\nArchitecture: all\nMaintainer: t\nDescription: t\n' > "$P/rx-zz/DEBIAN/control"
        echo x > "$P/rx-zz/opt/rx/versao-tema" ;;
      estranho)
        mkdir -p "$P/bash/DEBIAN"
        printf 'Package: bash\nVersion: 0\nArchitecture: all\nMaintainer: t\nDescription: t\n' > "$P/bash/DEBIAN/control" ;;
    esac
    RX_PACOTES="$P" "$PROJ/ferramentas/gerar-atualizacao.sh" "$1" >/dev/null
}
tema() { cat "$R/opt/rx/versao-tema" 2>/dev/null; }
versao() { cat "$R/var/lib/rx-update/versao" 2>/dev/null; }

echo "1. Primeira instalação"
gerar 2026.12.10; cp "$T/dist/rx-2026.12.10.rxu" "$R/roms/update/"
RXU aplicar >/dev/null
checa "versão gravada" [ "$(versao)" = 2026.12.10 ]
checa "arquivo do pacote instalado" [ "$(tema)" = 2026.12.10 ]
checa "rx-update instalado na raiz" [ -x "$R/usr/local/bin/rx-update" ]
checa "atalho no menu Opções instalado" [ -x "$R/opt/system/Atualizar-Sistema.sh" ]
checa ".rxu movido para aplicadas/" [ -f "$R/roms/update/aplicadas/rx-2026.12.10.rxu" ]

echo "2. Verificar sem nada novo"
checa "verificar retorna 1" '! RXU verificar >/dev/null' 

echo "3. Arquivo corrompido é recusado"
gerar 2026.12.11; cp "$T/dist/rx-2026.12.11.rxu" "$T/corrompido.rxu"
mkdir "$T/c"; tar -xf "$T/corrompido.rxu" -C "$T/c"; printf 'X' | dd of="$(ls "$T"/c/pacotes/rx-teste_*.deb)" bs=1 seek=200 conv=notrunc status=none
tar -cf "$T/corrompido.rxu" -C "$T/c" manifesto SHA256SUMS SHA256SUMS.sig pacotes
saida=$(RXU aplicar "$T/corrompido.rxu" 2>&1); rc=$?
checa "falha com checksum" [ $rc -ne 0 ]
checa "mensagem fala de checksum" 'grep -q checksum <<< "$saida"' 
checa "nada mudou" '[ "$(versao)" = 2026.12.10 ] && [ "$(tema)" = 2026.12.10 ]'

echo "4. Pacote que não é rx-* é recusado"
gerar 2026.12.12 estranho
saida=$(RXU aplicar "$T/dist/rx-2026.12.12.rxu" 2>&1); rc=$?
checa "falha" [ $rc -ne 0 ]
checa "mensagem cita o pacote" 'grep -q "pacote bash" <<< "$saida"' 
checa "nada mudou" [ "$(versao)" = 2026.12.10 ]

echo "5. Falha no meio da instalação volta sozinho"
gerar 2026.12.13 conflito
saida=$(RXU aplicar "$T/dist/rx-2026.12.13.rxu" 2>&1); rc=$?
checa "falha" [ $rc -ne 0 ]
checa "avisou que voltou" 'grep -q "voltou para 2026.12.10" <<< "$saida"' 
checa "versão continua 2026.12.10" [ "$(versao)" = 2026.12.10 ]
checa "arquivo voltou ao conteúdo antigo" [ "$(tema)" = 2026.12.10 ]
checa "rx-zz não ficou instalado" '! dpkg-query --admindir="$R/var/lib/dpkg" -W -f="\${db:Status-Abbrev}" rx-zz 2>/dev/null | grep -q "^ii"' 

echo "6. Atualização normal e voltar"
RXU aplicar "$T/dist/rx-2026.12.11.rxu" >/dev/null
checa "atualizou para 2026.12.11" '[ "$(versao)" = 2026.12.11 ] && [ "$(tema)" = 2026.12.11 ]'
RXU voltar >/dev/null
checa "voltou para 2026.12.10" '[ "$(versao)" = 2026.12.10 ] && [ "$(tema)" = 2026.12.10 ]'
checa "segundo voltar é recusado" '! RXU voltar >/dev/null 2>&1' 

echo "7. Versão mais velha é recusada sem --forcar"
RXU aplicar "$T/dist/rx-2026.12.11.rxu" >/dev/null
saida=$(RXU aplicar "$T/dist/rx-2026.12.10.rxu" 2>&1); rc=$?
checa "recusou" '[ $rc -ne 0 ] && [ "$(versao)" = 2026.12.11 ]'
RXU aplicar "$T/dist/rx-2026.12.10.rxu" --forcar >/dev/null
checa "--forcar reinstala" [ "$(versao)" = 2026.12.10 ]

echo "8. Assinatura"
export GNUPGHOME_OUTRA="$T/outra-chave"; mkdir -m 700 "$GNUPGHOME_OUTRA"
GNUPGHOME="$GNUPGHOME_OUTRA" gpg --batch --quiet --passphrase '' --quick-gen-key "intrusa" ed25519 sign never 2>/dev/null
P8="$T/pacotes-8"; rm -rf "$P8"; cp -a "$T/pacotes-2026.12.11" "$P8"
RX_GNUPGHOME="$GNUPGHOME_OUTRA" RX_PACOTES="$P8" "$PROJ/ferramentas/gerar-atualizacao.sh" 2026.12.20 >/dev/null
saida=$(RXU aplicar "$T/dist/rx-2026.12.20.rxu" 2>&1); rc=$?
checa "assinada por outra chave é recusada" '[ $rc -ne 0 ] && grep -q "assinatura inválida" <<< "$saida"'
mkdir "$T/s"; tar -xf "$T/dist/rx-2026.12.11.rxu" -C "$T/s"
tar -cf "$T/sem-assinatura.rxu" -C "$T/s" manifesto SHA256SUMS pacotes
saida=$(RXU aplicar "$T/sem-assinatura.rxu" 2>&1); rc=$?
checa "sem assinatura é recusada" '[ $rc -ne 0 ] && grep -q "sem assinatura" <<< "$saida"'
sed -i 's/^versao=.*/versao=2099.01.01/' "$T/s/manifesto"
tar -cf "$T/manifesto-trocado.rxu" -C "$T/s" manifesto SHA256SUMS SHA256SUMS.sig pacotes
saida=$(RXU aplicar "$T/manifesto-trocado.rxu" 2>&1); rc=$?
checa "manifesto alterado é recusado" '[ $rc -ne 0 ] && grep -q checksum <<< "$saida"'
checa "nada mudou" '[ "$(versao)" = 2026.12.10 ]'

echo "9. Baixar da internet (simulado com file://)"
rm -f "$R"/roms/update/*.rxu
saida=$(RX_URL="file://$T/dist/rx-2026.12.10.rxu" RXU baixar 2>&1); rc=$?
checa "mesma versão: não baixa" '[ $rc -ne 0 ] && grep -q "versão mais nova" <<< "$saida" && ! ls "$R"/roms/update/*.rxu >/dev/null 2>&1'
saida=$(RX_URL="file://$T/dist/rx-2026.12.11.rxu" RXU baixar 2>&1); rc=$?
checa "versão nova: salva na pasta update" '[ $rc -eq 0 ] && [ -f "$R/roms/update/rx-2026.12.11.rxu" ]'
saida=$(RX_URL="file://$T/nao-existe.rxu" RXU baixar 2>&1); rc=$?
checa "sem conexão: erro claro" '[ $rc -ne 0 ] && grep -q "não consegui baixar" <<< "$saida"'
RXU aplicar >/dev/null
checa "instala o que baixou" '[ "$(versao)" = 2026.12.11 ]'

echo "10. Pacotes reais do projeto numa raiz nova"
R2="$T/raiz2"; mkdir -p "$R2"/var/lib/dpkg/{info,updates,triggers} "$R2/home/ark/.emulationstation"
touch "$R2"/var/lib/dpkg/{status,available}
ES_ORIGINAL='<?xml version="1.0"?>
<string name="ThemeSet" value="es-theme-switch" />
<string name="CollectionSystemsAuto" value="favorites" />
<string name="psx.governor" value="powersave" />'
echo "$ES_ORIGINAL" > "$R2/home/ark/.emulationstation/es_settings.cfg"
RA2="$R2/home/ark/.config/retroarch"; mkdir -p "$RA2/config/Snes9x"
printf 'video_driver = "gl"\nsavestate_auto_save = "false"\nsavestate_auto_load = "false"\n' > "$RA2/retroarch.cfg"
echo '#reference "meu-filtro.glslp"' > "$RA2/config/Snes9x/snes.glslp"     # filtro salvo pelo usuário
"$PROJ/ferramentas/gerar-atualizacao.sh" 2026.12.30 >/dev/null
R2X() { RX_RAIZ="$R2" RX_DPKG_OPCOES="--root=$R2 --force-not-root --force-bad-path --log=$T/dpkg2.log" RX_DPKGQ_OPCOES="--admindir=$R2/var/lib/dpkg" fakeroot "$PROJ/pacotes/rx-update/usr/local/bin/rx-update" "$@"; }
R2X aplicar "$T/dist/rx-2026.12.30.rxu" >/dev/null
checa "os 5 pacotes do projeto instalados" '[ "$(dpkg-query --admindir="$R2/var/lib/dpkg" -W -f="\${Package} " "rx-*")" = "rx-continuar rx-desempenho rx-filtros rx-tema rx-update " ]'
checa "tema XMB na pasta do EmulationStation" '[ -f "$R2/usr/bin/emulationstation/themes/es-theme-xmb/theme.xml" ]'
checa "animação de boot e serviço" '[ -f "$R2/usr/local/share/rx6h/boot.mp4" ] && [ -L "$R2/etc/systemd/system/multi-user.target.wants/rx6h-bootanim.service" ]'
checa "serviço de ajustes no boot" '[ -L "$R2/etc/systemd/system/multi-user.target.wants/rx-ganchos.service" ]'
checa "ajustes pendentes marcados" '[ -f "$R2/var/lib/rx-update/ganchos-pendentes" ]'
R2X ganchos >/dev/null; R2X ganchos >/dev/null      # duas vezes: não pode duplicar
CFG="$R2/home/ark/.emulationstation/es_settings.cfg"
checa "escolha do usuário mantida (psx=powersave)" '[ "$(grep -c "psx.governor" "$CFG")" = 1 ] && grep -q "psx.governor\" value=\"powersave" "$CFG"'
checa "n64 recebeu performance" 'grep -q "n64.governor\" value=\"performance" "$CFG"'
checa "nes recebeu ondemand" 'grep -q "nes.governor\" value=\"ondemand" "$CFG"'
checa "rodar duas vezes não duplica" '[ "$(grep -c "n64.governor" "$CFG")" = 1 ]'
checa "cópia do original guardada" 'cmp -s <(echo "$ES_ORIGINAL") "$CFG.rx-original"'
checa "tema escolhido não foi trocado" 'grep -q "ThemeSet\" value=\"es-theme-switch" "$CFG"'

echo "11. Filtros de tela"
G="$RA2/config/Gambatte/gb.glslp"
checa "GB no Gambatte ganhou grade de LCD" 'head -1 "$G" | grep -qx "# rx-filtros" && grep -q "handheld/zfast-lcd.glslp" "$G"'
checa "SNES no Snes9x 2005 ganhou linhas de TV" 'grep -q "crt/zfast-crt.glslp" "$RA2/config/Snes9x 2005/snes.glslp"'
checa "filtro do usuário no Snes9x mantido" '[ "$(cat "$RA2/config/Snes9x/snes.glslp")" = "#reference \"meu-filtro.glslp\"" ]'
checa "PS1 sem filtro" '! ls "$RA2"/config/PCSX* >/dev/null 2>&1'
mkdir -p "$R2/home/ark/.config/rx"; touch "$R2/home/ark/.config/rx/filtros-desligados"
RX_RAIZ="$R2" fakeroot "$R2/usr/share/rx-update/ganchos.d/30-filtros"
checa "desligar remove os nossos" '[ ! -e "$G" ] && [ ! -e "$RA2/config/Snes9x 2005/snes.glslp" ]'
checa "desligar mantém o do usuário" '[ -f "$RA2/config/Snes9x/snes.glslp" ]'
rm "$R2/home/ark/.config/rx/filtros-desligados"; RX_RAIZ="$R2" fakeroot "$R2/usr/share/rx-update/ganchos.d/30-filtros"
checa "ligar de novo recria" '[ -f "$G" ]'

echo "12. Continuar de onde parou"
checa "save automático ligado" 'grep -qx "savestate_auto_save = \"true\"" "$RA2/retroarch.cfg" && grep -qx "savestate_auto_load = \"true\"" "$RA2/retroarch.cfg"'
checa "resto do retroarch.cfg intacto" 'grep -qx "video_driver = \"gl\"" "$RA2/retroarch.cfg" && [ "$(grep -c savestate_auto_save "$RA2/retroarch.cfg")" = 1 ]'
checa "coleção recent somada às favoritas" 'grep -q "CollectionSystemsAuto\" value=\"favorites,recent\"" "$CFG"'
checa "abre em Jogados recentemente" 'grep -q "StartupSystem\" value=\"recent\"" "$CFG" && grep -q "StartupOnGameList\" value=\"true\"" "$CFG"'
sed -i 's/StartupSystem" value="recent"/StartupSystem" value="snes"/; s/savestate_auto_load = "true"/savestate_auto_load = "false"/' "$CFG" "$RA2/retroarch.cfg"
R2X ganchos >/dev/null
checa "mudanças do usuário depois ficam valendo" 'grep -q "StartupSystem\" value=\"snes\"" "$CFG" && grep -qx "savestate_auto_load = \"false\"" "$RA2/retroarch.cfg"'

echo
[ $falhas -eq 0 ] && echo "Todos os testes passaram." || { echo "$falhas falha(s)."; exit 1; }
