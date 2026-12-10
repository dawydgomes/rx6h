#!/bin/bash
# Menu Opções › Atualizar-Sistema: interface do rx-update no aparelho.
# Segue o padrão dos scripts do dArkOS (Wifi.sh): dialog no tty1 + gptokeyb para os botões.

RXU=/usr/local/bin/rx-update
MUDOU=0
height=15
width=55

sudo chmod 666 /dev/tty1
reset
printf "\e[?25l" > /dev/tty1          # esconde o cursor
export TERM=linux
export XDG_RUNTIME_DIR=/run/user/$UID/

if [[ -e "/dev/input/by-path/platform-odroidgo2-joypad-event-joystick" ]]; then
  sudo setfont /usr/share/consolefonts/Lat7-Terminus16.psf.gz
else
  sudo setfont /usr/share/consolefonts/Lat7-TerminusBold22x11.psf.gz
fi

Sair() {
  trap - EXIT                          # evita rodar duas vezes (chamada direta + trap)
  printf "\033c" > /dev/tty1
  pgrep -f gptokeyb | sudo xargs -r kill -9
  sudo setfont /usr/share/consolefonts/Lat7-Terminus20x10.psf.gz
  if [ $MUDOU -eq 1 ]; then
    # Os ajustes mexem nas configurações do EmulationStation: ele precisa estar fechado,
    # senão grava as dele por cima ao sair. Este menu roda dentro do serviço do ES, então
    # parar o ES mataria o menu no meio: a sequência vai para uma unidade separada.
    printf "\n\n  Aplicando ajustes e recarregando o menu...\n" > /dev/tty1
    sudo systemd-run --no-block --collect --unit=rx-recarregar /bin/bash -c \
      "systemctl stop emulationstation; $RXU ganchos; systemctl start emulationstation"
  fi
  exit 0
}

Aviso() { dialog --title "Atualizar sistema" --msgbox "\n$1" $height $width > /dev/tty1; }

Executar() { # Executar <texto de espera> <args do rx-update...>
  local espera="$1"; shift
  dialog --infobox "\n$espera" 5 $width > /dev/tty1
  SAIDA=$(sudo "$RXU" "$@" 2>&1); return $?
}

Instalar() {
  Executar "Procurando atualizações no cartão..." verificar
  if [ $? -ne 0 ]; then Aviso "$SAIDA\n\nCopie o arquivo .rxu para a pasta update/ do cartão\nou use Buscar na internet."; return; fi
  dialog --title "Atualizar sistema" --yesno "\n$SAIDA\n\nInstalar agora?" $height $width > /dev/tty1 || return
  if Executar "Instalando, não desligue o aparelho..." aplicar; then
    MUDOU=1
    Aviso "$SAIDA\n\nO menu vai recarregar ao sair."
  else
    Aviso "$SAIDA"
  fi
}

Baixar() {
  if ! Executar "Buscando na internet..." baixar; then
    Aviso "$SAIDA\n\nConfira se o Wi-Fi está ligado (Opções › Wifi)."
    return
  fi
  Instalar
}

Voltar() {
  Executar "Lendo versões..." status
  dialog --title "Voltar versão" --yesno "\n$SAIDA\n\nDesfazer a última atualização?" $height $width > /dev/tty1 || return
  if Executar "Voltando, não desligue o aparelho..." voltar; then MUDOU=1; fi
  Aviso "$SAIDA"
}

Menu() {
  local escolha
  while true; do
    escolha=$(dialog --title "Atualizar sistema - versão $(cat /var/lib/rx-update/versao 2>/dev/null || echo '?')" --cancel-label "Sair" \
      --menu "Escolha com o direcional e confirme com A" $height $width 5 \
      1 "Buscar na internet" \
      2 "Instalar do cartão (pasta update)" \
      3 "Ver versão instalada" \
      4 "Voltar versão anterior" \
      5 "Sair" 2>&1 > /dev/tty1) || Sair   # tela no tty1, escolha volta pelo stderr
    case $escolha in
      1) Baixar ;;
      2) Instalar ;;
      3) Executar "Lendo versões..." status; Aviso "$SAIDA" ;;
      4) Voltar ;;
      *) Sair ;;
    esac
  done
}

[ -x "$RXU" ] || { Aviso "rx-update não está instalado."; Sair; }

# Botões do controle viram teclas para o dialog (mesmo esquema do Wifi.sh).
sudo chmod 666 /dev/uinput
export SDL_GAMECONTROLLERCONFIG_FILE="/opt/inttools/gamecontrollerdb.txt"
pgrep -f gptokeyb | sudo xargs -r kill -9
/opt/inttools/gptokeyb -1 "Atualizar-Sistema.sh" -c "/opt/inttools/keys.gptk" > /dev/null 2>&1 &

printf "\033c" > /dev/tty1
dialog --clear
trap Sair EXIT
Menu
