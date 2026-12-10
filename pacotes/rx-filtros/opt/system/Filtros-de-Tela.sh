#!/bin/bash
# Menu Opções › Filtros-de-Tela: liga ou desliga os filtros automáticos do rx-filtros.
# Mesmo padrão do Atualizar-Sistema.sh (dialog no tty1 + gptokeyb).

FLAG=/home/ark/.config/rx/filtros-desligados
GANCHO=/usr/share/rx-update/ganchos.d/30-filtros
height=12
width=55

sudo chmod 666 /dev/tty1
reset
printf "\e[?25l" > /dev/tty1
export TERM=linux
if [[ -e "/dev/input/by-path/platform-odroidgo2-joypad-event-joystick" ]]; then
  sudo setfont /usr/share/consolefonts/Lat7-Terminus16.psf.gz
else
  sudo setfont /usr/share/consolefonts/Lat7-TerminusBold22x11.psf.gz
fi

Sair() {
  trap - EXIT
  printf "\033c" > /dev/tty1
  pgrep -f gptokeyb | sudo xargs -r kill -9
  sudo setfont /usr/share/consolefonts/Lat7-Terminus20x10.psf.gz
  exit 0
}

sudo chmod 666 /dev/uinput
export SDL_GAMECONTROLLERCONFIG_FILE="/opt/inttools/gamecontrollerdb.txt"
pgrep -f gptokeyb | sudo xargs -r kill -9
/opt/inttools/gptokeyb -1 "Filtros-de-Tela.sh" -c "/opt/inttools/keys.gptk" > /dev/null 2>&1 &
trap Sair EXIT

[ -f "$FLAG" ] && estado="DESLIGADOS" || estado="LIGADOS"
dialog --title "Filtros de tela" --yes-label "Ligar" --no-label "Desligar" --yesno \
  "\nGrade de LCD nos portáteis e linhas de TV nos consoles de mesa.\n\nAgora estão: $estado" $height $width > /dev/tty1
case $? in
  0) rm -f "$FLAG" ;;
  1) mkdir -p "$(dirname "$FLAG")" && touch "$FLAG" ;;
  *) Sair ;;
esac
sudo "$GANCHO"
[ -f "$FLAG" ] && estado="desligados" || estado="ligados"
dialog --title "Filtros de tela" --msgbox "\nFiltros $estado.\nVale a partir do próximo jogo aberto." $height $width > /dev/tty1
Sair
