-- Tự động khởi động Fcitx5 dưới nền khi Hyprland bắt đầu
hl.on("hyprland.start", function()
    hl.exec_cmd("fcitx5 -d --replace")
    hl.exec_cmd("hyprctl setcursor MacTahoe-dark-cursors 24")
end)
