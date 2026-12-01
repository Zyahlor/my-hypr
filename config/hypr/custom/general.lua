-- Tùy chỉnh cá nhân: Tốc độ chuột touchpad và scroll
-- File này không bị ghi đè khi cập nhật dots-hyprland

hl.config({
    input = {
        -- Tăng tốc độ chuột chung (giá trị từ -1.0 đến 1.0, mặc định là 0.0)
        sensitivity = 0.35,

        touchpad = {
            -- Tốc độ cuộn trang (scroll), tăng từ 0.7 lên 0.9 để mượt và nhanh hơn
            scroll_factor = 0.9
        }
    }
})

-- Tùy chọn cấu hình riêng cho touchpad phần cứng của máy (ELAN0788)
hl.device({
    name = "elan0788:00-04f3:321a-touchpad",
    sensitivity = 0.4
})
