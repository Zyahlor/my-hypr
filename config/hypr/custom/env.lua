-- Biến môi trường cho bộ gõ Fcitx5 (hỗ trợ các ứng dụng Qt, XWayland, SDL)
hl.env("XMODIFIERS", "@im=fcitx")
hl.env("QT_IM_MODULE", "fcitx")
hl.env("SDL_IM_MODULE", "fcitx")

-- Cursor theme
hl.env("XCURSOR_THEME", "MacTahoe-dark-cursors")
hl.env("XCURSOR_SIZE", "24")
