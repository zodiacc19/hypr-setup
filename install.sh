#!/bin/bash
# ============================================================
# 🚀 Hyprland setup - instalação/aplicação completa
# ------------------------------------------------------------
# Execute como root: sudo ./install.sh
# O script:
#  - instala pacotes (pacman + AUR)
#  - aplica dotfiles/configurações
#  - copia wallpapers para ~/Wallpapers
#  - configura Docker
#  - define Fish como shell padrão
#  - aplica ajustes finais e reinicia o sistema
# ============================================================

set -e

GREEN="\e[32m"
YELLOW="\e[33m"
RED="\e[31m"
BLUE="\e[34m"
RESET="\e[0m"

BASE_DIR="$(cd "$(dirname "$0")" && pwd)"

if [[ $EUID -ne 0 ]]; then
  echo -e "${RED}⚠️ Por favor, execute como root:${RESET}"
  echo "sudo $0"
  exit 1
fi

TARGET_USER="${SUDO_USER:-$(logname 2>/dev/null || true)}"
if [[ -z "$TARGET_USER" || "$TARGET_USER" == "root" ]]; then
  echo -e "${RED}❌ Não foi possível identificar o usuário normal (use sudo).${RESET}"
  exit 1
fi

TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
if [[ -z "$TARGET_HOME" || ! -d "$TARGET_HOME" ]]; then
  echo -e "${RED}❌ Não foi possível determinar o HOME de $TARGET_USER.${RESET}"
  exit 1
fi

export BASE_DIR TARGET_USER TARGET_HOME

print_section() {
  echo -e "\n${BLUE}====================================================${RESET}"
  echo -e "${YELLOW}$1${RESET}"
  echo -e "${BLUE}====================================================${RESET}\n"
}

print_section "📦 Instalando pacotes"
bash "$BASE_DIR/scripts/packages.sh"

print_section "🗂️ Aplicando configurações (dotfiles)"
bash "$BASE_DIR/config.sh"

print_section "🐳 Configurando Docker"
usermod -aG docker "$TARGET_USER"
systemctl enable docker.service
systemctl start docker.service || true

print_section "🐟 Definindo Fish como shell padrão"
FISH_PATH="$(command -v fish || true)"
if [[ -n "$FISH_PATH" ]]; then
  if ! grep -qx "$FISH_PATH" /etc/shells; then
    echo "$FISH_PATH" >> /etc/shells
  fi
  chsh -s "$FISH_PATH" "$TARGET_USER"
  echo -e "${GREEN}✅ Shell padrão de $TARGET_USER alterado para $FISH_PATH${RESET}"
else
  echo -e "${RED}❌ Fish não encontrado no sistema.${RESET}"
  exit 1
fi

print_section "🔧 Ajustes finais"
# Atualiza diretórios padrão do usuário (Pictures, Downloads, etc.)
runuser -u "$TARGET_USER" -- xdg-user-dirs-update || true

# Garante permissões de execução dos scripts do Hyprland
if [[ -d "$TARGET_HOME/.config/hypr/scripts" ]]; then
  chmod +x "$TARGET_HOME"/.config/hypr/scripts/* 2>/dev/null || true
fi
if [[ -d "$TARGET_HOME/.config/hypr/UserScripts" ]]; then
  chmod +x "$TARGET_HOME"/.config/hypr/UserScripts/* 2>/dev/null || true
fi

# Garante que o caminho esperado pelos scripts exista (~/Pictures/wallpapers)
runuser -u "$TARGET_USER" -- mkdir -p "$TARGET_HOME/Pictures"
if [[ ! -e "$TARGET_HOME/Pictures/wallpapers" ]]; then
  ln -sfn "$TARGET_HOME/Wallpapers" "$TARGET_HOME/Pictures/wallpapers"
fi

# Garante dono correto dos arquivos copiados
chown -R "$TARGET_USER:$TARGET_USER" "$TARGET_HOME/.config" "$TARGET_HOME/.themes" "$TARGET_HOME/Wallpapers" 2>/dev/null || true
[[ -e "$TARGET_HOME/Pictures/wallpapers" ]] && chown -h "$TARGET_USER:$TARGET_USER" "$TARGET_HOME/Pictures/wallpapers" 2>/dev/null || true

# Habilita NetworkManager (útil na instalação mínima)
if command -v NetworkManager >/dev/null 2>&1 || pacman -Qi networkmanager >/dev/null 2>&1; then
  systemctl enable NetworkManager.service >/dev/null 2>&1 || true
fi

# Garante display manager (tela de login).
# O Hyprland NÃO inclui display manager; o perfil Hyprland do archinstall normalmente instala o SDDM.
if pacman -Qi sddm >/dev/null 2>&1 || command -v sddm >/dev/null 2>&1; then
  systemctl enable sddm.service >/dev/null 2>&1 || true
  echo -e "${GREEN}✅ SDDM detectado e habilitado (tela de login).${RESET}"
elif systemctl list-unit-files | grep -qE '^(gdm|lightdm|ly|greetd)\.service'; then
  echo -e "${GREEN}✅ Display manager existente detectado (mantido).${RESET}"
else
  echo -e "${YELLOW}⚠️ Nenhum display manager (SDDM/GDM/LightDM/ly/greetd) detectado.${RESET}"
  echo -e "${YELLOW}   O Hyprland não traz tela de login por si só. No archinstall, selecione o perfil Hyprland (que inclui SDDM).${RESET}"
fi

echo -e "${GREEN}✅ Ajustes finais concluídos.${RESET}"

print_section "✅ Tudo aplicado com sucesso!"
echo -e "${GREEN}Configuração concluída.${RESET}"
echo -e "${YELLOW}Observações:${RESET}"
echo -e "- Usuário: $TARGET_USER"
echo -e "- Shell padrão: $FISH_PATH"
echo -e "- Wallpapers: $TARGET_HOME/Wallpapers"
echo -e "- Confirme os nomes dos monitores com: hyprctl monitors (HDMI-A-1 / VGA-1)"
echo
echo -e "${RED}⚠️ O PC irá reiniciar sozinho em 15 segundos :D${RESET}"

for i in $(seq 15 -1 1); do
  echo -e "${YELLOW}Reiniciando em ${i}s...${RESET}"
  sleep 1
done

reboot
