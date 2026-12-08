# hypr-setup

Setup automatizado do meu ambiente Arch Linux + Hyprland.

## O que faz
- Instala pacotes (pacman + AUR, com escolha `yay` ou `paru`)
- Aplica dotfiles do Hyprland/Waybar/Rofi/SwayNC/etc. (`dotfiles/.config`)
- Copia temas (`dotfiles/.themes`)
- Copia config do Fish (`outher/fish` -> `~/.config/fish`)
- Copia wallpapers para `~/Wallpapers` (e cria link de compatibilidade `~/Pictures/wallpapers`)
- Configura Docker (`usermod -aG docker $USER`, enable/start do serviço)
- Define Fish como shell padrão
- Ajusta permissões/symlinks/caminhos para o usuário alvo

## Uso
```bash
git clone <seu-repo>
cd hypr-setup
sudo ./install.sh
```

## Estrutura
- `install.sh` - orquestra tudo
- `scripts/packages.sh` - instalação de pacotes (pacman + AUR)
- `config.sh` - aplica configs/dotfiles/wallpapers
- `dotfiles/` - `.config` e `.themes`
- `outher/fish/` - config do fish
- `Wallpapers/` - wallpapers (copiados para `~/Wallpapers`)

## Atalhos (Keybinds)

| Atalho | Ação |
|---|---|
| `SUPER + SPACE` | Menu de apps (Rofi) |
| `SUPER + ENTER` | Abrir terminal (Kitty) |
| `SUPER + Q` | Fechar janela ativa |
| `SUPER + L` | Bloquear tela (Hyprlock) |
| `CTRL + SHIFT + TAB` | Abrir btop (monitor de sistema) |
| `SUPER + T` | Abrir gerenciador de arquivos (Thunar) |
| `SUPER + D` | Menu de apps/janelas (Rofi) |
| `SUPER + SHIFT + Return` | Terminal dropdown (Pyprland) |
| `SUPER + SHIFT + S` | Screenshot (área, via Swappy) |
| `SUPER + Print` | Screenshot (tela inteira) |
| `SUPER + SHIFT + N` | Painel de notificações (SwayNC) |
| `CTRL + ALT + P` | Menu de logout (wlogout) |

> Configuração completa dos atalhos em `~/.config/hypr/configs/Keybinds.conf` e `~/.config/hypr/UserConfigs/UserKeybinds.conf`.

## Notas
- O script configura Docker, define Fish como shell padrão, aplica as configs e ao final mostra um aviso de que o PC reiniciará sozinho em 15 segundos.
- O Hyprland não inclui display manager; ao usar o perfil Hyprland do archinstall, o SDDM (tela de login) já vem instalado. O script habilita o SDDM se ele estiver presente.
- Confirme os nomes dos monitores com `hyprctl monitors` e ajuste `~/.config/hypr/UserConfigs/Monitors.conf` se necessário.
