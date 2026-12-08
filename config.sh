#!/bin/bash
# ============================================================
# 🗂️ Aplica configurações (dotfiles) do hypr-setup
# ------------------------------------------------------------
# - Copia .config e .themes para o HOME do usuário
# - Copia configs do fish (outher/fish) para ~/.config/fish
# - Copia Wallpapers para ~/Wallpapers
# - Ajusta caminhos/symlinks para o usuário alvo
# ============================================================

set -e

GREEN="\e[32m"
YELLOW="\e[33m"
RED="\e[31m"
BLUE="\e[34m"
RESET="\e[0m"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="${BASE_DIR:-$SCRIPT_DIR}"

# Permite rodar standalone (sudo ./config.sh) ou chamado pelo install.sh
if [[ -z "${TARGET_USER:-}" || -z "${TARGET_HOME:-}" ]]; then
  if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}⚠️ Execute como root (sudo ./config.sh) para aplicar no usuário correto.${RESET}"
    exit 1
  fi
  TARGET_USER="${SUDO_USER:-$(logname 2>/dev/null || true)}"
  TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
fi

if [[ -z "$TARGET_USER" || "$TARGET_USER" == "root" || -z "$TARGET_HOME" ]]; then
  echo -e "${RED}❌ Não foi possível identificar o usuário alvo.${RESET}"
  exit 1
fi

DOTFILES_DIR="$BASE_DIR/dotfiles"
WALLPAPERS_SRC="$BASE_DIR/Wallpapers"
FISH_SRC="$BASE_DIR/outher/fish"

echo -e "${BLUE}==>${RESET} Usuário alvo: ${GREEN}$TARGET_USER${RESET}"
echo -e "${BLUE}==>${RESET} HOME alvo:     ${GREEN}$TARGET_HOME${RESET}"

copy_dir_contents() {
  local src="$1"
  local dst="$2"
  mkdir -p "$dst"
  if command -v rsync >/dev/null 2>&1; then
    rsync -a "$src/" "$dst/"
  else
    cp -a "$src/." "$dst/"
  fi
}

# 1) .config (Hyprland/Waybar/Rofi/etc. vindos do Hyprlust)
if [[ -d "$DOTFILES_DIR/.config" ]]; then
  echo -e "${YELLOW}📁 Copiando .config...${RESET}"
  mkdir -p "$TARGET_HOME/.config"
  copy_dir_contents "$DOTFILES_DIR/.config" "$TARGET_HOME/.config"
else
  echo -e "${RED}❌ Não encontrado: $DOTFILES_DIR/.config${RESET}"
  exit 1
fi

# 2) .themes
if [[ -d "$DOTFILES_DIR/.themes" ]]; then
  echo -e "${YELLOW}🎨 Copiando .themes...${RESET}"
  mkdir -p "$TARGET_HOME/.themes"
  copy_dir_contents "$DOTFILES_DIR/.themes" "$TARGET_HOME/.themes"
else
  echo -e "${YELLOW}⚠️ Pasta .themes não encontrada (pulando).${RESET}"
fi

# 3) Fish config (do outher/fish)
if [[ -d "$FISH_SRC" ]]; then
  echo -e "${YELLOW}🐟 Copiando config do fish...${RESET}"
  mkdir -p "$TARGET_HOME/.config/fish"
  copy_dir_contents "$FISH_SRC" "$TARGET_HOME/.config/fish"
else
  echo -e "${YELLOW}⚠️ Config do fish não encontrada em $FISH_SRC (pulando).${RESET}"
fi

# 3b) Outras configs do outher/
if [[ -d "$BASE_DIR/outher/ghostty" ]]; then
  echo -e "${YELLOW}👻 Copiando config do ghostty...${RESET}"
  mkdir -p "$TARGET_HOME/.config/ghostty"
  copy_dir_contents "$BASE_DIR/outher/ghostty" "$TARGET_HOME/.config/ghostty"
fi

if [[ -f "$BASE_DIR/outher/topgrade.toml" ]]; then
  echo -e "${YELLOW}⬆️  Copiando topgrade.toml...${RESET}"
  mkdir -p "$TARGET_HOME/.config"
  cp -f "$BASE_DIR/outher/topgrade.toml" "$TARGET_HOME/.config/topgrade.toml"
fi

if [[ -d "$BASE_DIR/outher/zed" ]]; then
  echo -e "${YELLOW}📝 Copiando config do Zed...${RESET}"
  mkdir -p "$TARGET_HOME/.config/zed"
  copy_dir_contents "$BASE_DIR/outher/zed" "$TARGET_HOME/.config/zed"
fi

# 4) Wallpapers -> ~/Wallpapers (pedido)
if [[ -d "$WALLPAPERS_SRC" ]]; then
  echo -e "${YELLOW}🖼️  Copiando Wallpapers para ~/Wallpapers...${RESET}"
  mkdir -p "$TARGET_HOME/Wallpapers"
  copy_dir_contents "$WALLPAPERS_SRC" "$TARGET_HOME/Wallpapers"

  # Compatibilidade com scripts que esperam ~/Pictures/wallpapers
  mkdir -p "$TARGET_HOME/Pictures"
  if [[ ! -e "$TARGET_HOME/Pictures/wallpapers" ]]; then
    ln -sfn "$TARGET_HOME/Wallpapers" "$TARGET_HOME/Pictures/wallpapers"
  fi
else
  echo -e "${YELLOW}⚠️ Pasta Wallpapers não encontrada em $WALLPAPERS_SRC (pulando).${RESET}"
fi

# 5) Ajustes de paths específicos (garante funcionamento no usuário alvo)
echo -e "${YELLOW}🔧 Ajustando caminhos/symlinks...${RESET}"

# Waybar: recria symlinks relativos (portáveis)
if [[ -d "$TARGET_HOME/.config/waybar" ]]; then
  rm -f "$TARGET_HOME/.config/waybar/config" "$TARGET_HOME/.config/waybar/style.css"
  ln -sfn "configs/[TOP] wallust_new" "$TARGET_HOME/.config/waybar/config"
  ln -sfn "style/[Dark] Purpl.css" "$TARGET_HOME/.config/waybar/style.css"
fi

# Rofi: garante .current_wallpaper apontando para um wallpaper existente
mkdir -p "$TARGET_HOME/.config/rofi"
if [[ -f "$TARGET_HOME/.config/hypr/wallpaper_effects/.wallpaper_current" ]]; then
  ln -sfn "../hypr/wallpaper_effects/.wallpaper_current" "$TARGET_HOME/.config/rofi/.current_wallpaper"
elif [[ -d "$TARGET_HOME/Wallpapers" ]]; then
  first_wall="$(find "$TARGET_HOME/Wallpapers" -type f | head -n 1 || true)"
  if [[ -n "$first_wall" ]]; then
    ln -sfn "$first_wall" "$TARGET_HOME/.config/rofi/.current_wallpaper"
  fi
fi

# Remove marcador de first-boot para o initial-boot.sh rodar na primeira sessão
rm -f "$TARGET_HOME/.config/hypr/.initial_startup_done"

# Ajusta caminhos hardcoded /home/hypr ou /home/CHANGE_ME (se existirem)
python3 - <<'PY'
import os, pathlib
home = os.environ.get('TARGET_HOME', '')
user = os.environ.get('TARGET_USER', '')
if not home:
    raise SystemExit(0)
root = pathlib.Path(home) / '.config'
if not root.exists():
    raise SystemExit(0)
repls = {
    '/home/hypr': home,
    '/home/CHANGE_ME': home,
    'file:///home/$USER': f'file://{home}',
}
# only touch text-like small config files
for p in root.rglob('*'):
    if not p.is_file():
        continue
    # skip binaries/images
    if p.suffix.lower() in {'.png','.jpg','.jpeg','.gif','.webp','.ttf','.otf','.so'}:
        continue
    try:
        data = p.read_text(errors='ignore')
    except Exception:
        continue
    new = data
    for a,b in repls.items():
        new = new.replace(a,b)
    # fix qt color_scheme_path to absolute home path (qt5ct/qt6ct don't expand $HOME/~ reliably)
    if p.name in ('qt5ct.conf','qt6ct.conf'):
        new = new.replace('color_scheme_path=~/.config/qt5ct/colors/Catppuccin-Mocha.conf', f'color_scheme_path={home}/.config/qt5ct/colors/Catppuccin-Mocha.conf')
        new = new.replace('color_scheme_path=~/.config/qt6ct/colors/Catppuccin-Mocha.conf', f'color_scheme_path={home}/.config/qt6ct/colors/Catppuccin-Mocha.conf')
    if new != data:
        try:
            p.write_text(new)
        except Exception:
            pass
PY

# Permissões
chown -R "$TARGET_USER:$TARGET_USER" "$TARGET_HOME/.config" "$TARGET_HOME/.themes" "$TARGET_HOME/Wallpapers" 2>/dev/null || true
chmod +x "$TARGET_HOME"/.config/hypr/scripts/* 2>/dev/null || true
chmod +x "$TARGET_HOME"/.config/hypr/UserScripts/* 2>/dev/null || true

echo -e "${GREEN}✅ Configurações aplicadas.${RESET}"
