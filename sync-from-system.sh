#!/usr/bin/env bash
# Đồng bộ lại toàn bộ dotfiles hiện tại trên máy vào repo này trước khi git commit/push
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

echo "[INFO] Đang đồng bộ cấu hình từ hệ thống vào $REPO_DIR..."

for d in hypr fcitx5 environment.d kitty foot fish matugen Kvantum gtk-3.0 gtk-4.0 cava fuzzel wlogout fontconfig xdg-desktop-portal kde-material-you-colors zshrc.d; do
    if [[ -d "$HOME/.config/$d" ]]; then
        rsync -a --delete --exclude='*.bak*' --exclude='*.old' --exclude='cached_layouts' --exclude='__pycache__' "$HOME/.config/$d" "$REPO_DIR/config/"
    fi
done

mkdir -p "$REPO_DIR/config/illogical-impulse"
rsync -a --delete --exclude='installed_listfile' --exclude='installed_true' "$HOME/.config/illogical-impulse/" "$REPO_DIR/config/illogical-impulse/"

for qsub in ii end4-pC cheatsheet hypr-tweaks; do
    if [[ -d "$HOME/.config/quickshell/$qsub" ]]; then
        mkdir -p "$REPO_DIR/config/quickshell"
        rsync -a --delete --exclude='.git' --exclude='__pycache__' --exclude='*.bak*' "$HOME/.config/quickshell/$qsub" "$REPO_DIR/config/quickshell/"
    fi
done

for f in starship.toml kdeglobals dolphinrc konsolerc darklyrc; do
    [[ -f "$HOME/.config/$f" ]] && cp -a "$HOME/.config/$f" "$REPO_DIR/config/"
done

ln -sfn gtk-Dark.css "$REPO_DIR/config/gtk-4.0/gtk.css"
ln -sfn gtk-Dark.css "$REPO_DIR/config/gtk-4.0/gtk-dark.css"

[[ -f "$HOME/.zshrc" ]] && cp -a "$HOME/.zshrc" "$REPO_DIR/home/.zshrc"
[[ -f "$HOME/.p10k.zsh" ]] && cp -a "$HOME/.p10k.zsh" "$REPO_DIR/home/.p10k.zsh"
mkdir -p "$REPO_DIR/home/.icons/default"
[[ -f "$HOME/.icons/default/index.theme" ]] && cp -a "$HOME/.icons/default/index.theme" "$REPO_DIR/home/.icons/default/index.theme"
if [[ -f "$HOME/.local/share/applications/hypr-tweaks.desktop" ]]; then
    mkdir -p "$REPO_DIR/home/.local/share/applications"
    cp -a "$HOME/.local/share/applications/hypr-tweaks.desktop" "$REPO_DIR/home/.local/share/applications/"
fi

if [[ -d "$HOME/scripts" ]]; then
    rsync -a --delete --exclude='__pycache__' "$HOME/scripts/" "$REPO_DIR/scripts/"
fi

echo "[OK] Đồng bộ hoàn tất! Kiểm tra thay đổi bằng: git status"
