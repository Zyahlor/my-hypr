#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
DO_BACKUP=true

RUN_PACKAGES=false
RUN_QUICKSHELL=false
RUN_VENV=false
RUN_THEMES=false
RUN_SHELL=false
RUN_DOTFILES=false
RUN_SERVICES=false

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

info()  { echo -e "${BLUE}[INFO]${NC} $*"; }
ok()    { echo -e "${GREEN}[OK]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
err()   { echo -e "${RED}[ERR]${NC} $*" >&2; }

usage() {
    cat <<EOF
Cách dùng: ./install.sh [TÙY CHỌN]

Nếu không truyền tùy chọn nào, script sẽ chạy toàn bộ (--all).

Tùy chọn:
  --all          Cài đặt tất cả các bước (mặc định)
  --packages     Cài gói Arch (pacman) + AUR (yay)
  --quickshell   Clone giao diện Quickshell (end4-pC)
  --venv         Tạo Python venv cho illogical-impulse (~/.local/state/quickshell/.venv)
  --themes       Cài MacTahoe GTK theme + icon/cursor theme
  --shell        Cài Oh My Zsh + Powerlevel10k
  --dotfiles     Copy cấu hình (~/.config, ~/, ~/scripts)
  --services     Bật systemd services (NetworkManager, bluetooth, pipewire) & thêm user groups
  --no-backup    Không sao lưu config cũ trước khi ghi đè
  -h, --help     Hiển thị hướng dẫn này
EOF
}

if [[ $EUID -eq 0 ]]; then
    err "Không chạy script này bằng root/sudo. Script sẽ tự hỏi sudo khi cần."
    exit 1
fi

if [[ $# -eq 0 ]]; then
    RUN_PACKAGES=true
    RUN_QUICKSHELL=true
    RUN_VENV=true
    RUN_THEMES=true
    RUN_SHELL=true
    RUN_DOTFILES=true
    RUN_SERVICES=true
else
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --all)
                RUN_PACKAGES=true; RUN_QUICKSHELL=true; RUN_VENV=true
                RUN_THEMES=true; RUN_SHELL=true; RUN_DOTFILES=true; RUN_SERVICES=true
                ;;
            --packages)   RUN_PACKAGES=true ;;
            --quickshell) RUN_QUICKSHELL=true ;;
            --venv)       RUN_VENV=true ;;
            --themes)     RUN_THEMES=true ;;
            --shell)      RUN_SHELL=true ;;
            --dotfiles)   RUN_DOTFILES=true ;;
            --services)   RUN_SERVICES=true ;;
            --no-backup)  DO_BACKUP=false ;;
            -h|--help)    usage; exit 0 ;;
            *)            err "Tùy chọn không hợp lệ: $1"; usage; exit 1 ;;
        esac
        shift
    done
fi

read_pkg_list() {
    grep -vE '^\s*(#|$)' "$1"
}

ensure_aur_helper() {
    if command -v yay >/dev/null 2>&1; then
        AUR_HELPER="yay"
    elif command -v paru >/dev/null 2>&1; then
        AUR_HELPER="paru"
    else
        info "Chưa có AUR helper, đang cài yay-bin..."
        sudo pacman -S --needed --noconfirm git base-devel
        local tmpdir
        tmpdir="$(mktemp -d)"
        git clone --depth=1 https://aur.archlinux.org/yay-bin.git "$tmpdir/yay-bin"
        (cd "$tmpdir/yay-bin" && makepkg -si --noconfirm)
        rm -rf "$tmpdir"
        AUR_HELPER="yay"
    fi
    ok "Sử dụng AUR helper: $AUR_HELPER"
}

install_packages() {
    info "Cập nhật hệ thống và cài đặt gói Arch chính thức..."
    mapfile -t PACMAN_PKGS < <(read_pkg_list "$REPO_DIR/packages/pacman.txt")
    # Tự động xử lý xung đột gói (vd: jack2 -> pipewire-jack, pulseaudio -> pipewire-pulse)
    sudo pacman -Syu --needed --noconfirm --ask 4 "${PACMAN_PKGS[@]}"
    ok "Đã cài xong các gói chính thức."

    ensure_aur_helper
    # Tự động giới hạn số luồng biên dịch nếu RAM thấp (< 10GB) để tránh OOM kill khi build quickshell-git
    local mem_mb
    mem_mb="$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo 2>/dev/null || echo 8192)"
    if (( mem_mb < 5000 )); then
        export CMAKE_BUILD_PARALLEL_LEVEL=1
        export MAKEFLAGS="-j1"
        warn "Phát hiện RAM thấp (${mem_mb}MB), giới hạn build AUR 1 luồng để tránh tràn RAM."
    elif (( mem_mb < 10000 )); then
        export CMAKE_BUILD_PARALLEL_LEVEL=2
        export MAKEFLAGS="-j2"
        info "Phát hiện RAM ${mem_mb}MB, giới hạn build AUR 2 luồng cho ổn định."
    fi
    info "Cài đặt các gói AUR..."
    mapfile -t AUR_PKGS < <(read_pkg_list "$REPO_DIR/packages/aur.txt")
    "$AUR_HELPER" -S --needed --noconfirm --ask 4 "${AUR_PKGS[@]}"
    ok "Đã cài xong các gói AUR."
}

install_quickshell_config() {
    local target="$HOME/.config/quickshell/end4-pC"
    mkdir -p "$HOME/.config/quickshell"
    if [[ -d "$target/.git" ]]; then
        info "Cập nhật Quickshell config (end4-pC)..."
        git -C "$target" pull --ff-only || warn "Không thể pull tự động $target, giữ nguyên bản hiện tại."
    else
        info "Clone Quickshell config (pctrade/end4-pC)..."
        rm -rf "$target"
        git clone --depth=1 https://github.com/pctrade/end4-pC.git "$target"
    fi
    # Cho phép các popup phụ (Lịch, RAM/CPU, Clock Widget...) ăn độ trong suốt & blur
    local app_qml="$target/modules/common/Appearance.qml"
    if [[ -f "$app_qml" ]]; then
        sed -i 's|property color colUiPopupBackground: Config?.options.appearance.uiBackground === "oled" ? "#000000" : colLayer1Base|property color colUiPopupBackground: Config?.options.appearance.uiBackground === "oled" ? ColorUtils.transparentize("#000000", root.backgroundTransparency) : ColorUtils.transparentize(colLayer1Base, root.backgroundTransparency)|g' "$app_qml"
    fi
    ok "Quickshell end4-pC đã sẵn sàng."
}

install_python_venv() {
    local venv_dir="$HOME/.local/state/quickshell/.venv"
    info "Tạo Python virtual environment tại $venv_dir..."
    mkdir -p "$(dirname "$venv_dir")"
    if command -v uv >/dev/null 2>&1; then
        uv venv --clear "$venv_dir"
        uv pip install --python "$venv_dir/bin/python" -r "$REPO_DIR/packages/requirements.txt"
    else
        python3 -m venv "$venv_dir"
        "$venv_dir/bin/pip" install --upgrade pip
        "$venv_dir/bin/pip" install -r "$REPO_DIR/packages/requirements.txt"
    fi
    ok "Python venv cho Quickshell đã sẵn sàng."
}

install_themes() {
    info "Cài đặt MacTahoe GTK theme, icons & cursors..."
    local tmpdir
    tmpdir="$(mktemp -d)"

    if [[ ! -d "$HOME/.themes/MacTahoe-Dark" ]]; then
        git clone --depth=1 https://github.com/vinceliuice/MacTahoe-gtk-theme.git "$tmpdir/MacTahoe-gtk-theme"
        "$tmpdir/MacTahoe-gtk-theme/install.sh" -c dark -l || warn "Cài MacTahoe GTK theme gặp cảnh báo."
    else
        ok "MacTahoe GTK theme đã tồn tại."
    fi

    if [[ ! -d "$HOME/.local/share/icons/MacTahoe-dark-cursors" ]]; then
        git clone --depth=1 https://github.com/vinceliuice/MacTahoe-icon-theme.git "$tmpdir/MacTahoe-icon-theme"
        "$tmpdir/MacTahoe-icon-theme/install.sh" -b || warn "Cài MacTahoe icon theme gặp cảnh báo."
        if [[ -d "$tmpdir/MacTahoe-icon-theme/cursors/dist-dark" ]]; then
            mkdir -p "$HOME/.local/share/icons"
            cp -r "$tmpdir/MacTahoe-icon-theme/cursors/dist-dark" "$HOME/.local/share/icons/MacTahoe-dark-cursors"
        fi
    else
        ok "MacTahoe icon/cursor theme đã tồn tại."
    fi

    rm -rf "$tmpdir"
    fc-cache -fv >/dev/null 2>&1 || true
    ok "Hoàn tất cài đặt themes & fonts cache."
}

install_shell() {
    info "Cài đặt Oh My Zsh & Powerlevel10k..."
    if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
        RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
    fi
    local p10k_dir="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"
    if [[ ! -d "$p10k_dir" ]]; then
        git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$p10k_dir"
    fi
    ok "Oh My Zsh & Powerlevel10k đã sẵn sàng."
}

backup_if_exists() {
    local path="$1"
    if [[ "$DO_BACKUP" == true && -e "$path" ]]; then
        local rel="${path#"$HOME/"}"
        mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
        cp -a "$path" "$BACKUP_DIR/$rel"
    fi
}

deploy_dotfiles() {
    info "Triển khai dotfiles..."
    mkdir -p "$HOME/.config" "$HOME/.icons/default" "$HOME/scripts"

    # ~/.config items
    for item in "$REPO_DIR/config"/*; do
        local name
        name="$(basename "$item")"
        if [[ "$name" == "quickshell" ]]; then
            mkdir -p "$HOME/.config/quickshell"
            for qsub in ii cheatsheet hypr-tweaks; do
                if [[ -d "$item/$qsub" ]]; then
                    backup_if_exists "$HOME/.config/quickshell/$qsub"
                    rsync -a "$item/$qsub" "$HOME/.config/quickshell/"
                fi
            done
        else
            backup_if_exists "$HOME/.config/$name"
            rsync -a "$item" "$HOME/.config/"
        fi
    done

    # ~/ home files
    for f in .zshrc .p10k.zsh; do
        if [[ -f "$REPO_DIR/home/$f" ]]; then
            backup_if_exists "$HOME/$f"
            cp -a "$REPO_DIR/home/$f" "$HOME/$f"
        fi
    done
    if [[ -f "$REPO_DIR/home/.icons/default/index.theme" ]]; then
        backup_if_exists "$HOME/.icons/default/index.theme"
        cp -a "$REPO_DIR/home/.icons/default/index.theme" "$HOME/.icons/default/index.theme"
    fi
    if [[ -d "$REPO_DIR/home/.local/share/applications" ]]; then
        mkdir -p "$HOME/.local/share/applications"
        rsync -a "$REPO_DIR/home/.local/share/applications/" "$HOME/.local/share/applications/"
        sed -i "s|/home/bao|$HOME|g" "$HOME/.local/share/applications/hypr-tweaks.desktop" 2>/dev/null || true
    fi

    # ~/scripts
    backup_if_exists "$HOME/scripts"
    rsync -a "$REPO_DIR/scripts/" "$HOME/scripts/"
    chmod +x "$HOME/scripts/"*.sh "$HOME/scripts/"*.py 2>/dev/null || true
    find "$HOME/.config/hypr" -type f -name '*.sh' -exec chmod +x {} + 2>/dev/null || true

    # Cập nhật đường dẫn /home/bao -> $HOME nếu username mới khác "bao"
    if [[ "$HOME" != "/home/bao" ]]; then
        for target in \
            "$HOME/.config/gtk-3.0/bookmarks" \
            "$HOME/.config/illogical-impulse/config.json" \
            "$HOME/.config/hypr/hyprlock/colors.conf"; do
            if [[ -f "$target" ]]; then
                sed -i "s|/home/bao|$HOME|g" "$target"
            fi
        done
    fi

    if [[ "$DO_BACKUP" == true && -d "$BACKUP_DIR" ]]; then
        info "Config cũ đã được sao lưu tại: $BACKUP_DIR"
    fi
    ok "Đã triển khai xong dotfiles."
}

enable_services() {
    info "Bật các dịch vụ cần thiết & cấu hình quyền user..."
    sudo systemctl enable --now NetworkManager.service || true
    sudo systemctl enable --now bluetooth.service || true
    sudo systemctl enable --now power-profiles-daemon.service || true

    systemctl --user enable --now pipewire.service pipewire-pulse.service wireplumber.service 2>/dev/null || true
    xdg-user-dirs-update || true
    xdg-mime default org.gnome.Nautilus.desktop inode/directory || true

    # Nhóm quyền cho brightness/ddcutil/ydotool
    sudo usermod -aG video,input "$USER" || true
    getent group i2c >/dev/null && sudo usermod -aG i2c "$USER" || true

    if [[ "$(basename "$SHELL")" != "zsh" ]] && command -v zsh >/dev/null 2>&1; then
        warn "Bạn có thể đổi shell mặc định sang zsh bằng lệnh: chsh -s \$(which zsh)"
    fi
    # Tự động thêm cấu hình tương thích nếu đang cài trong máy ảo VMware
    local virt_type
    virt_type="$(systemd-detect-virt 2>/dev/null || echo none)"
    if [[ "$virt_type" == "vmware" ]]; then
        info "Phát hiện môi trường VMware — tự động cấu hình AQ_NO_MODIFIERS=1 & con trỏ phần mềm..."
        grep -qxF "AQ_NO_MODIFIERS=1" /etc/environment 2>/dev/null || echo "AQ_NO_MODIFIERS=1" | sudo tee -a /etc/environment >/dev/null
        if ! grep -q "WLR_NO_HARDWARE_CURSORS" "$HOME/.config/hypr/custom/env.lua" 2>/dev/null; then
            printf '\n-- VMware compatibility\nhl.env("WLR_NO_HARDWARE_CURSORS", "1")\n' >> "$HOME/.config/hypr/custom/env.lua"
        fi
    fi
    mkdir -p "$HOME/.local/state/quickshell/user/generated"
    ok "Hoàn tất cấu hình services."
}

$RUN_PACKAGES   && install_packages
$RUN_QUICKSHELL && install_quickshell_config
$RUN_VENV       && install_python_venv
$RUN_THEMES     && install_themes
$RUN_SHELL      && install_shell
$RUN_DOTFILES   && deploy_dotfiles
$RUN_SERVICES   && enable_services

echo ""
ok "Cài đặt hoàn tất! Đăng xuất hoặc khởi động lại máy, sau đó chạy 'Hyprland' từ TTY (hoặc chọn Hyprland trên Display Manager nếu bạn cài thêm ly/sddm)."
