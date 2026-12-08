#!/bin/bash
# ============================================================
# 💻 Instalação automatizada de programas no Arch Linux Hyprland
# ------------------------------------------------------------
# - Instala pacotes via pacman e AUR
# - Permite escolher entre yay e paru
# - Instala o helper AUR escolhido caso necessário
# - Mantém execução segura e limpa
# ============================================================

set -e

# Cores
GREEN="\e[32m"
YELLOW="\e[33m"
RED="\e[31m"
RESET="\e[0m"

# Lista de pacotes oficiais (pacman)
PACMAN_PKGS=(
  # Fontes
  noto-fonts
  noto-fonts-cjk
  noto-fonts-emoji
  ttf-dejavu
  ttf-font-awesome
  inter-font
  ttf-jetbrains-mono-nerd
  ttf-cascadia-code-nerd

  # Hyprland / Desktop
  hyprland
  xdg-desktop-portal-hyprland
  xdg-desktop-portal-gtk
  xdg-user-dirs
  xdg-utils
  waybar
  rofi
  swaync
  kitty
  thunar
  thunar-archive-plugin
  file-roller
  hyprlock
  hypridle
  polkit-kde-agent
  wl-clipboard
  cliphist
  grim
  slurp
  swappy
  jq
  libnotify
  brightnessctl
  pamixer
  pavucontrol
  playerctl
  imagemagick
  python
  networkmanager
  network-manager-applet
  nm-connection-editor
  pipewire
  pipewire-pulse
  wireplumber
  qt5ct
  qt6ct
  kvantum
  nwg-look
  nwg-displays
  fastfetch
  btop
  yazi
  cava
  matugen
  papirus-icon-theme

  # Shells
  fish
  fisher
  fzf
  eza
  bat
  less
  zoxide
  starship
  zsh
  zsh-autosuggestions
  zsh-syntax-highlighting
  zsh-history-substring-search

  # Desenvolvimento / Programação
  jdk-openjdk
  rust
  rust-src
  rust-analyzer
  go
  gopls
  mise
  nodejs
  nvm
  npm
  # zed
  typescript
  neovim

  # Containers / DevOps
  docker
  docker-compose
  # podman-desktop
  lazydocker
  lazygit

  # Segurança / Hacking
  aircrack-ng
  nmap
  rustscan
  openbsd-netcat
  exploitdb
  metasploit
  sqlmap
  whois
  hydra
  foremost
  gobuster

  # Bancos de dados
  postgresql

  # Design
  # gimp
  # inkscape
  # krita

  # Áudio / Vídeo
  vlc
  vlc-plugin-ffmpeg
  ffmpeg
  gst-plugins-good
  gst-plugins-bad
  gst-plugins-ugly
  gst-libav
  x264
  x265
  libdvdcss
  libdvdread
  libdvdnav

  # IA
  opencode
  openai-codex
)

# Lista de pacotes do AUR
AUR_PKGS=(
  claude-code
  antigravity-cli
  topgrade-bin
  moonbit
  ngrok
  herdr-bin
  herdr-core-bin
  brave-bin

  # Hyprland
  swww
  wallust
  wlogout
  python-pyprland
  aylurs-gtk-shell
  iio-hyprland-git
  bibata-cursor-theme
  flat-remix
  # wvkbd-mobintl
)

# Verifica se é root
if [[ $EUID -ne 0 ]]; then
  echo -e "${RED}⚠️ Por favor, execute como root:${RESET}"
  echo "sudo $0"
  exit 1
fi

# Identifica o usuário que executou o sudo
TARGET_USER="${SUDO_USER:-$(logname 2>/dev/null || true)}"

if [[ -z "$TARGET_USER" || "$TARGET_USER" == "root" ]]; then
  echo -e "${RED}❌ Não foi possível identificar o usuário normal.${RESET}"
  exit 1
fi

echo -e "${YELLOW}🔄 Atualizando o sistema...${RESET}"
pacman -Syu --noconfirm || {
  echo -e "${RED}❌ Falha ao atualizar o sistema.${RESET}"
  exit 1
}

echo -e "${YELLOW}📦 Instalando pacotes oficiais...${RESET}"
pacman -S --noconfirm --needed "${PACMAN_PKGS[@]}"

# Escolha do gerenciador AUR
echo
echo -e "${YELLOW}🔍 Escolha seu gerenciador AUR:${RESET}"
echo
echo "1) Yay"
echo "2) Paru"
echo

while true; do
  read -rp "Digite sua opção (1 ou 2): " AUR_CHOICE

  case "$AUR_CHOICE" in
    1)
      AUR_HELPER="yay"
      AUR_REPO="https://aur.archlinux.org/yay.git"
      break
      ;;
    2)
      AUR_HELPER="paru"
      AUR_REPO="https://aur.archlinux.org/paru.git"

      echo
      echo -e "${YELLOW}⚠️ A instalação do Paru pode demorar.${RESET}"
      echo "Isso acontece porque o pacote precisa ser compilado durante a instalação."
      echo

      read -rp "Deseja continuar? (s/N): " CONFIRM

      if [[ "$CONFIRM" =~ ^[sS]$ ]]; then
        break
      fi
      ;;
    *)
      echo -e "${RED}❌ Opção inválida. Escolha 1 ou 2.${RESET}"
      ;;
  esac
done

echo
echo -e "${GREEN}🎯 Helper selecionado: $AUR_HELPER${RESET}"

# Verifica se o helper escolhido já está instalado
if ! command -v "$AUR_HELPER" >/dev/null 2>&1; then

  echo -e "${YELLOW}📦 Instalando dependências necessárias...${RESET}"
  pacman -S --needed --noconfirm git base-devel

  echo -e "${YELLOW}🔧 Instalando $AUR_HELPER...${RESET}"

  runuser -u "$TARGET_USER" -- bash -c '
    TMP_DIR=$(mktemp -d)
    trap "rm -rf \"$TMP_DIR\"" EXIT

    git clone "'"$AUR_REPO"'" "$TMP_DIR/'"$AUR_HELPER"'"
    cd "$TMP_DIR/'"$AUR_HELPER"'"
    makepkg -si --noconfirm
  '

  if ! command -v "$AUR_HELPER" >/dev/null 2>&1; then
    echo -e "${RED}❌ Falha ao instalar $AUR_HELPER.${RESET}"
    exit 1
  fi

else
  echo -e "${GREEN}✅ $AUR_HELPER já está instalado.${RESET}"
fi

echo -e "${GREEN}🎯 Usando AUR helper: $AUR_HELPER${RESET}"

# Instalação dos pacotes AUR
if [[ ${#AUR_PKGS[@]} -gt 0 ]]; then
  echo -e "${YELLOW}🌐 Instalando pacotes do AUR...${RESET}"

  runuser -u "$TARGET_USER" -- "$AUR_HELPER" \
    -S --noconfirm --needed "${AUR_PKGS[@]}"
fi

echo
echo -e "${GREEN}✅ Tudo instalado com sucesso!${RESET}"
