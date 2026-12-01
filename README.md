# Hyprland Dotfiles (Arch Linux + illogical-impulse / end4-pC)

Kho lưu trữ cấu hình Hyprland hoàn chỉnh để cài đặt trực tiếp trên **Arch Linux tối giản (minimal)** mà **không cần cài KDE Plasma Desktop Environment** trước.

## Bao gồm những gì?

- **Hyprland (Lua config)** + `hypridle` + `hyprlock` + tùy chỉnh cá nhân (`~/.config/hypr/custom/`)
- **Quickshell (`end4-pC` / `illogical-impulse`)**: tự động clone `pctrade/end4-pC`, tạo Python `.venv` bằng `uv`, cài đầy đủ các gói phụ thuộc (chỉ cài vài tiện ích lẻ như `dolphin`, `polkit-kde-agent`, `bluedevil` mà `illogical-impulse` cần — không cài full KDE Plasma)
- **Custom Scripts (`~/scripts`)**: `infinite-desktop` & các script điều hướng/di chuyển cửa sổ
- **Terminal & Shell**: `kitty`, `foot`, `fish`, `zsh` + Oh My Zsh + Powerlevel10k (`.zshrc`, `.p10k.zsh`), `starship`
- **Bộ gõ tiếng Việt**: `fcitx5` + `fcitx5-unikey` + biến môi trường `environment.d/im.conf`
- **Giao diện**: `MacTahoe` GTK theme & icon/cursor theme (`MacTahoe-dark-cursors`), `Kvantum`, `Matugen`, GTK3/GTK4, font chữ đầy đủ

---

## Cài đặt trên máy Arch Linux mới (tối giản)

Khi dùng `archinstall`, chỉ cần chọn profile **Minimal** (không cần chọn KDE/GNOME), nhớ chọn `NetworkManager` và `git`.

Sau khi boot vào Arch mới:

```bash
git clone https://github.com/Zyahlor/my-hypr.git ~/my-hypr
cd ~/my-hypr
chmod +x install.sh
./install.sh
```

Sau khi cài xong:
1. Đổi shell mặc định sang Zsh (nếu muốn): `chsh -s $(which zsh)`
2. Khởi động lại máy (`reboot`)
3. Đăng nhập ở TTY và gõ `Hyprland` (hoặc cài thêm một Display Manager nhẹ như `ly` hay `sddm`: `sudo pacman -S ly && sudo systemctl enable ly.service`).

---

## Cài đặt từng phần (tùy chọn)

Bạn có thể chạy riêng từng bước nếu cần:

```bash
./install.sh --packages     # Chỉ cài gói pacman + AUR
./install.sh --quickshell   # Chỉ clone/update end4-pC
./install.sh --venv         # Chỉ tạo lại Python venv cho Quickshell
./install.sh --themes       # Chỉ cài MacTahoe theme & icons/cursors
./install.sh --shell        # Chỉ cài Oh My Zsh + Powerlevel10k
./install.sh --dotfiles     # Chỉ copy dotfiles (tự động backup config cũ)
./install.sh --services     # Chỉ bật services & user groups
```

---

## Cập nhật repo khi bạn chỉnh sửa config trên máy hiện tại

Mỗi khi bạn thay đổi cấu hình Hyprland, keybinds, scripts, fcitx5, v.v. trên máy đang dùng, chỉ cần chạy:

```bash
./sync-from-system.sh
git add -A
git commit -m "update dotfiles"
git push
```
