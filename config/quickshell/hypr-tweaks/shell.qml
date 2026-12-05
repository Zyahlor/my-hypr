import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    // Material You palette (synced live from illogical-impulse/matugen colors.json)
    property var palette: ({
        surface_container_low: "#1b1c1d",
        surface_container: "#1f2021",
        surface_container_high: "#292a2b",
        surface_container_highest: "#343536",
        on_surface: "#e4e2e3",
        on_surface_variant: "#c7c6c7",
        primary: "#bdc8d3",
        on_primary: "#27323b",
        primary_container: "#3d4852",
        on_primary_container: "#d9e4f0",
        secondary_container: "#41474d",
        on_secondary_container: "#dde3ea",
        outline_variant: "#464748",
        error: "#ffb4ab",
        error_container: "#93000a",
        on_error_container: "#ffdad6",
        scrim: "#000000"
    })

    // Full state
    property var options: ({})
    property bool blurAllApps: false
    property bool blurPopupsAll: false
    property real layerIgnoreAlpha: 0.20
    property var shellTransparency: ({ enable: true, bg: 0.11, content: 0.57 })
    property var appRules: []
    property var gestures: []
    property var keybinds: []
    property var defaultApps: []
    property var anim: ({
        windowsSpeed: 3.0,
        moveSpeed: 3.0,
        workspaceSpeed: 7.0,
        layerSpeed: 2.7,
        workspaceStyle: "slide"
    })
    property var runningApps: []

    property bool dirty: false
    property string statusText: "Thay đổi thanh trượt áp dụng trực tiếp • Bấm Lưu & Áp dụng để ghi vĩnh viễn"
    property int currentTab: 0

    // New keybind form state
    property bool kbSuper: true
    property bool kbCtrl: false
    property bool kbAlt: false
    property bool kbShift: false
    property string kbActionType: "exec"

    readonly property var tabs: [
        { id: "blur",     name: "Blur & Kính mờ",     icon: "blur_on" },
        { id: "apps",     name: "Blur & Quy tắc App", icon: "apps" },
        { id: "window",   name: "Cửa sổ & Viền",      icon: "rounded_corner" },
        { id: "shadow",   name: "Bóng & Làm tối",     icon: "contrast" },
        { id: "gestures", name: "Cử chỉ & Touchpad",  icon: "touch_app" },
        { id: "keybinds",    name: "Phím tắt",           icon: "keyboard" },
        { id: "presets",     name: "Hiệu ứng & Presets", icon: "auto_awesome" },
        { id: "defaultApps", name: "App mặc định",       icon: "star" }
    ]

    readonly property var tabControls: ({
        blur: [
            { type: "toggle", key: "decoration:blur:enabled",        label: "Bật hiệu ứng Blur tổng",   desc: "Bật/tắt toàn bộ hệ thống kính mờ của Hyprland" },
            { type: "slider", key: "decoration:blur:size",           label: "Độ rộng mờ (Size)",        desc: "Bán kính làm mờ nền phía sau", min: 1, max: 25, step: 1, decimals: 0 },
            { type: "slider", key: "decoration:blur:passes",         label: "Số lớp mờ (Passes)",       desc: "Càng cao càng mịn (tốn GPU hơn)", min: 1, max: 6, step: 1, decimals: 0 },
            { type: "slider", key: "decoration:blur:noise",          label: "Độ hạt kính (Noise)",      desc: "Tạo hiệu ứng kính nhám tinh tế", min: 0.0, max: 0.20, step: 0.01, decimals: 2 },
            { type: "slider", key: "decoration:blur:contrast",       label: "Độ tương phản (Contrast)", desc: "Tương phản nền phía sau blur", min: 0.50, max: 2.00, step: 0.02, decimals: 2 },
            { type: "slider", key: "decoration:blur:brightness",     label: "Độ sáng (Brightness)",     desc: "Độ sáng lớp kính mờ", min: 0.50, max: 2.00, step: 0.02, decimals: 2 },
            { type: "slider", key: "decoration:blur:vibrancy",       label: "Độ rực màu (Vibrancy)",    desc: "Tăng độ bão hòa màu xuyên qua kính mờ", min: 0.0, max: 1.0, step: 0.05, decimals: 2 },
            { type: "toggle", key: "decoration:blur:xray",                label: "X-Ray Blur",                    desc: "Nhìn xuyên thẳng xuống hình nền (tiết kiệm GPU)" },
            { type: "toggle", key: "decoration:blur:popups",              label: "Làm mờ Popups / Menu chuột phải", desc: "Áp dụng blur cho menu ngữ cảnh & popup ứng dụng" },
            { type: "slider", key: "decoration:blur:popups_ignorealpha",  label: "Ngưỡng alpha Popup ứng dụng",   desc: "Càng nhỏ càng dễ ăn blur trên menu trong suốt (0.0–0.9)", min: 0.0, max: 0.90, step: 0.05, decimals: 2 },
            { type: "toggle", key: "decoration:blur:input_methods",       label: "Làm mờ khung gõ Fcitx5",        desc: "Áp dụng blur cho popup bộ gõ tiếng Việt" },
            { type: "toggle", key: "decoration:blur:ignore_opacity",      label: "Blur độc lập độ mờ",            desc: "Giữ kính mờ đẹp ngay cả khi độ trong suốt thấp" }
        ],
        window: [
            { type: "slider", key: "decoration:rounding",         label: "Bo góc cửa sổ (Rounding)",     desc: "Độ bo tròn 4 góc cửa sổ (px)", min: 0, max: 36, step: 1, decimals: 0 },
            { type: "slider", key: "decoration:rounding_power",   label: "Độ cong Squircle",             desc: "2.0 = tròn chuẩn, 3.0–4.0 = kiểu macOS/iOS", min: 1.5, max: 5.0, step: 0.1, decimals: 1 },
            { type: "slider", key: "general:gaps_in",             label: "Khoảng cách trong (Gaps In)",  desc: "Khoảng hở giữa các cửa sổ", min: 0, max: 24, step: 1, decimals: 0 },
            { type: "slider", key: "general:gaps_out",            label: "Khoảng cách ngoài (Gaps Out)", desc: "Khoảng hở với viền màn hình", min: 0, max: 36, step: 1, decimals: 0 },
            { type: "slider", key: "general:border_size",         label: "Độ dày viền (Border Size)",    desc: "0 để ẩn hoàn toàn viền cửa sổ", min: 0, max: 6, step: 1, decimals: 0 },
            { type: "slider", key: "decoration:active_opacity",   label: "Độ mờ chung (Đang focus)",     desc: "1.00 = đặc, <1.00 = trong suốt khi đang chọn", min: 0.60, max: 1.00, step: 0.02, decimals: 2 },
            { type: "slider", key: "decoration:inactive_opacity", label: "Độ mờ chung (Không focus)",    desc: "Độ trong suốt của các cửa sổ nền", min: 0.55, max: 1.00, step: 0.02, decimals: 2 },
            { type: "slider", key: "input:follow_mouse",          label: "Di chuột tự focus (0..3)",     desc: "1 = di chuột vào tự focus, 2 = click mới focus", min: 0, max: 3, step: 1, decimals: 0 }
        ],
        shadow: [
            { type: "toggle", key: "decoration:shadow:enabled",      label: "Bật đổ bóng cửa sổ",      desc: "Tạo chiều sâu nổi cho cửa sổ" },
            { type: "slider", key: "decoration:shadow:range",        label: "Độ lan bóng (Range)",     desc: "Kích thước vùng đổ bóng", min: 0, max: 60, step: 2, decimals: 0 },
            { type: "slider", key: "decoration:shadow:render_power", label: "Độ gắt bóng (Power)",     desc: "1 = mềm tỏa rộng, 4 = sắc gọn", min: 1, max: 4, step: 1, decimals: 0 },
            { type: "toggle", key: "decoration:dim_inactive",        label: "Làm tối cửa sổ nền",      desc: "Giảm sáng nhẹ các cửa sổ không focus" },
            { type: "slider", key: "decoration:dim_strength",        label: "Mức làm tối cửa sổ nền",  desc: "Cường độ phủ tối khi không focus", min: 0.0, max: 0.50, step: 0.02, decimals: 2 },
            { type: "slider", key: "decoration:dim_special",         label: "Mức làm tối Scratchpad",  desc: "Làm tối nền khi mở workspace đặc biệt", min: 0.0, max: 0.80, step: 0.05, decimals: 2 }
        ],
        touchpad: [
            { type: "slider", key: "input:sensitivity",                      label: "Tốc độ chuột (Sensitivity)",   desc: "Từ -1.0 (chậm) đến 1.0 (nhanh)", min: -1.0, max: 1.0, step: 0.05, decimals: 2 },
            { type: "slider", key: "input:touchpad:scroll_factor",           label: "Tốc độ cuộn Touchpad",         desc: "Hệ số nhân tốc độ cuộn 2 ngón", min: 0.2, max: 2.5, step: 0.1, decimals: 1 },
            { type: "toggle", key: "input:touchpad:natural_scroll",          label: "Cuộn tự nhiên (Natural)",      desc: "Vuốt lên để cuộn xuống giống macOS" },
            { type: "toggle", key: "input:touchpad:tap-to-click",            label: "Chạm để click (Tap-to-click)", desc: "Chạm nhẹ touchpad thay vì nhấn mạnh" },
            { type: "toggle", key: "input:touchpad:disable_while_typing",    label: "Tắt touchpad khi đang gõ",     desc: "Chống chạm nhầm lòng bàn tay khi gõ phím" },
            { type: "slider", key: "gestures:workspace_swipe_distance",      label: "Độ dài vuốt đổi Workspace",    desc: "Càng nhỏ vuốt càng nhạy (px)", min: 200, max: 1200, step: 50, decimals: 0 },
            { type: "toggle", key: "gestures:workspace_swipe_invert",        label: "Đảo chiều vuốt Workspace",     desc: "Đảo ngược hướng vuốt trái/phải" },
            { type: "toggle", key: "gestures:workspace_swipe_forever",       label: "Vuốt liên tục nhiều Workspace",desc: "Cho phép vuốt qua nhiều workspace liên tiếp" }
        ],
        motion: [
            { type: "toggle", key: "animations:enabled",    label: "Bật hiệu ứng Animations",  desc: "Tắt để phản hồi tức thì và tiết kiệm pin" },
            { type: "toggle", key: "general:allow_tearing", label: "Allow Tearing (Gaming)",   desc: "Giảm độ trễ khung hình khi chơi game fullscreen" },
            { type: "slider", key: "cursor:zoom_factor",    label: "Phóng to màn hình (Zoom)", desc: "Phóng to tạm quanh con trỏ (không lưu khi reboot)", min: 1.0, max: 3.0, step: 0.1, decimals: 1 }
        ]
    })

    readonly property var blurModes: [
        { id: "both",     label: "Blur cả 2" },
        { id: "inactive", label: "Chỉ không focus" },
        { id: "off",      label: "Tắt Blur" },
        { id: "default",  label: "Mặc định" }
    ]

    readonly property var gestureDirections: ["horizontal", "vertical", "up", "down", "left", "right", "pinch"]
    readonly property var gestureActions: [
        { id: "workspace",  label: "Đổi Workspace" },
        { id: "move",       label: "Di chuyển cửa sổ" },
        { id: "fullscreen", label: "Fullscreen" },
        { id: "float",      label: "Float / Tile" },
        { id: "close",      label: "Đóng cửa sổ" },
        { id: "overview",   label: "Overview (Quickshell)" },
        { id: "unset",      label: "Tắt cử chỉ" }
    ]

    readonly property var keybindActionTypes: [
        { id: "exec",       label: "Chạy lệnh / App" },
        { id: "workspace",  label: "Chuyển Workspace" },
        { id: "close",      label: "Đóng cửa sổ" },
        { id: "fullscreen", label: "Fullscreen" },
        { id: "float",      label: "Float / Tile" }
    ]

    readonly property var animControls: [
        { field: "windowsSpeed",   label: "Tốc độ mở / đóng cửa sổ",   desc: "Số càng nhỏ càng nhanh (1.0 = siêu nhanh, 3.0 = mặc định, 8.0 = chậm mượt)", min: 0.5, max: 8.0, step: 0.2 },
        { field: "moveSpeed",      label: "Tốc độ di chuyển cửa sổ",    desc: "Thời gian trượt khi sắp xếp/di chuyển cửa sổ", min: 0.5, max: 8.0, step: 0.2 },
        { field: "workspaceSpeed", label: "Tốc độ chuyển Workspace",    desc: "Thời gian chuyển giữa các workspace (mặc định 7.0)", min: 1.0, max: 12.0, step: 0.5 },
        { field: "layerSpeed",     label: "Tốc độ Popup / Bar / Menu",  desc: "Thời gian hiện sidebar, menu, popup", min: 0.5, max: 6.0, step: 0.2 }
    ]
    readonly property var workspaceStyles: [
        { id: "slide",     label: "Trượt ngang (slide)" },
        { id: "slidevert", label: "Trượt dọc (slidevert)" },
        { id: "fade",      label: "Mờ dần (fade)" },
        { id: "slidefade", label: "Trượt + Mờ (slidefade)" }
    ]

    readonly property var presets: [
        {
            name: "macOS Glass (Blur toàn bộ)",
            icon: "blur_circular",
            desc: "Bật blur cho mọi cửa sổ, kính mờ sâu, góc squircle mềm, cửa sổ nền trong suốt nhẹ.",
            blurAllApps: true,
            options: {
                "decoration:blur:enabled": true, "decoration:blur:size": 12, "decoration:blur:passes": 4,
                "decoration:blur:noise": 0.04, "decoration:blur:contrast": 0.95, "decoration:blur:brightness": 1.0,
                "decoration:blur:vibrancy": 0.6, "decoration:blur:xray": false,
                "decoration:rounding": 18, "decoration:rounding_power": 3.0,
                "general:gaps_in": 5, "general:gaps_out": 8, "general:border_size": 1,
                "decoration:active_opacity": 0.94, "decoration:inactive_opacity": 0.85,
                "decoration:shadow:enabled": true, "decoration:shadow:range": 24, "decoration:shadow:render_power": 3,
                "animations:enabled": true
            }
        },
        {
            name: "Tiết kiệm pin / Siêu mượt",
            icon: "battery_saver",
            desc: "Tắt blur & đổ bóng, giữ bo góc gọn gàng, tối ưu GPU cho laptop.",
            blurAllApps: false,
            options: {
                "decoration:blur:enabled": false, "decoration:shadow:enabled": false,
                "decoration:rounding": 12, "decoration:rounding_power": 2.0,
                "general:gaps_in": 4, "general:gaps_out": 5, "general:border_size": 1,
                "decoration:active_opacity": 1.0, "decoration:inactive_opacity": 1.0,
                "decoration:dim_inactive": false, "animations:enabled": true
            }
        },
        {
            name: "Góc cạnh / Minimal",
            icon: "crop_square",
            desc: "Bo góc nhỏ, viền rõ nét, khoảng cách thoáng, blur nhẹ tinh tế.",
            blurAllApps: true,
            options: {
                "decoration:blur:enabled": true, "decoration:blur:size": 6, "decoration:blur:passes": 2,
                "decoration:blur:xray": true,
                "decoration:rounding": 6, "decoration:rounding_power": 2.0,
                "general:gaps_in": 6, "general:gaps_out": 10, "general:border_size": 2,
                "decoration:active_opacity": 1.0, "decoration:inactive_opacity": 0.92,
                "decoration:shadow:enabled": true, "decoration:shadow:range": 14, "decoration:shadow:render_power": 4,
                "animations:enabled": true
            }
        },
        {
            name: "Mặc định illogical-impulse",
            icon: "restart_alt",
            desc: "Thông số gốc chuẩn của bộ dotfile illogical-impulse.",
            blurAllApps: false,
            options: {
                "decoration:blur:enabled": true, "decoration:blur:size": 10, "decoration:blur:passes": 3,
                "decoration:blur:noise": 0.05, "decoration:blur:contrast": 0.89, "decoration:blur:brightness": 1.0,
                "decoration:blur:vibrancy": 0.5, "decoration:blur:xray": true, "decoration:blur:popups": false,
                "decoration:rounding": 18, "decoration:rounding_power": 2.5,
                "general:gaps_in": 4, "general:gaps_out": 5, "general:border_size": 1,
                "decoration:active_opacity": 1.0, "decoration:inactive_opacity": 0.9,
                "decoration:shadow:enabled": true, "decoration:shadow:range": 20, "decoration:shadow:render_power": 4,
                "decoration:dim_inactive": true, "decoration:dim_strength": 0.05, "decoration:dim_special": 0.2,
                "animations:enabled": true
            }
        }
    ]

    function colorOf(key, fallback) {
        return (palette && palette[key]) ? palette[key] : fallback;
    }

    function getOpt(key, fallback) {
        return (options && options[key] !== undefined) ? options[key] : fallback;
    }

    function setLive(key, val) {
        let next = Object.assign({}, options);
        next[key] = val;
        options = next;
        dirty = true;
        statusText = "Đã áp dụng trực tiếp • Bấm \"Lưu & Áp dụng\" để ghi vĩnh viễn";
        Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py", "--set", key, String(val)]);
    }

    function addAppRule(cls) {
        const clean = cls.trim();
        if (!clean) return;
        for (let i = 0; i < appRules.length; i++) {
            if (appRules[i].class.toLowerCase() === clean.toLowerCase()) {
                statusText = "App \"" + clean + "\" đã có trong danh sách!";
                return;
            }
        }
        let next = appRules.slice();
        next.unshift({
            class: clean,
            blurMode: "both",
            activeOpacity: 0.90,
            inactiveOpacity: 0.82,
            float: false,
            noDim: false
        });
        appRules = next;
        dirty = true;
        statusText = "Đã thêm quy tắc cho \"" + clean + "\" • Bấm \"Lưu & Áp dụng\" để có hiệu lực";
    }

    function updateAppRule(idx, field, val) {
        let next = appRules.slice();
        let copy = Object.assign({}, next[idx]);
        copy[field] = val;
        next[idx] = copy;
        appRules = next;
        dirty = true;
        statusText = "Đã chỉnh quy tắc app • Bấm \"Lưu & Áp dụng\" để có hiệu lực";
    }

    function removeAppRule(idx) {
        let next = appRules.slice();
        next.splice(idx, 1);
        appRules = next;
        dirty = true;
        statusText = "Đã xóa quy tắc app • Bấm \"Lưu & Áp dụng\" để áp dụng";
    }

    function updateGesture(idx, field, val) {
        let next = gestures.slice();
        let copy = Object.assign({}, next[idx]);
        copy[field] = val;
        next[idx] = copy;
        gestures = next;
        dirty = true;
        statusText = "Đã chỉnh cử chỉ touchpad • Bấm \"Lưu & Áp dụng\" để áp dụng";
    }

    function addGesture() {
        let next = gestures.slice();
        next.push({ fingers: 3, direction: "up", action: "overview" });
        gestures = next;
        dirty = true;
        statusText = "Đã thêm cử chỉ mới • Bấm \"Lưu & Áp dụng\" để áp dụng";
    }

    function removeGesture(idx) {
        let next = gestures.slice();
        next.splice(idx, 1);
        gestures = next;
        dirty = true;
        statusText = "Đã xóa cử chỉ • Bấm \"Lưu & Áp dụng\" để áp dụng";
    }

    function addKeybind(keyStr, argStr, descStr) {
        const k = keyStr.trim();
        if (!k) {
            statusText = "Vui lòng nhập tên phím (vd: F1, G, Space, Return)!";
            return false;
        }
        let m = [];
        if (kbSuper) m.push("SUPER");
        if (kbCtrl)  m.push("CTRL");
        if (kbAlt)   m.push("ALT");
        if (kbShift) m.push("SHIFT");
        let next = keybinds.slice();
        next.unshift({
            mods: m.join(" + "),
            key: k,
            actionType: kbActionType,
            arg: argStr.trim(),
            desc: descStr.trim() || (argStr.trim() ? ("Custom: " + argStr.trim()) : ("Custom: " + kbActionType))
        });
        keybinds = next;
        dirty = true;
        statusText = "Đã thêm phím tắt mới • Bấm \"Lưu & Áp dụng\" để kích hoạt";
        return true;
    }

    function removeKeybind(idx) {
        let next = keybinds.slice();
        next.splice(idx, 1);
        keybinds = next;
        dirty = true;
        statusText = "Đã xóa phím tắt • Bấm \"Lưu & Áp dụng\" để áp dụng";
    }

    function applyPreset(presetObj) {
        let next = Object.assign({}, options);
        const po = presetObj.options;
        for (const k in po) {
            next[k] = po[k];
            Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py", "--set", k, String(po[k])]);
        }
        options = next;
        blurAllApps = Boolean(presetObj.blurAllApps);
        dirty = true;
        statusText = "Đã áp dụng preset \"" + presetObj.name + "\" • Bấm \"Lưu & Áp dụng\" để giữ vĩnh viễn";
    }

    function setAnimLive(field, val) {
        let next = Object.assign({}, anim);
        next[field] = val;
        anim = next;
        dirty = true;
        statusText = "Đã đổi tốc độ animation trực tiếp • Bấm \"Lưu & Áp dụng\" để giữ vĩnh viễn";
        Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py", "--set-anim", field, String(val)]);
    }

    function setShellTrLive(enable, bg, content) {
        shellTransparency = { enable: enable, bg: bg, content: content };
        dirty = true;
        statusText = "Đã chỉnh độ trong suốt kính mờ hệ thống trực tiếp!";
        Quickshell.execDetached([
            "python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py",
            "--set-shell-tr", String(enable), String(bg), String(content)
        ]);
    }

    function setDefaultApp(catId, desktopId) {
        statusText = "Đang đặt ứng dụng mặc định...";
        setDefaultAppProc.command = [
            "python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py",
            "--set-default-app", catId, desktopId
        ];
        setDefaultAppProc.running = true;
    }

    function saveAll() {
        const payload = {
            options: options,
            blurAllApps: blurAllApps,
            blurPopupsAll: blurPopupsAll,
            layerIgnoreAlpha: layerIgnoreAlpha,
            shellTransparency: shellTransparency,
            appRules: appRules,
            gestures: gestures,
            keybinds: keybinds,
            anim: anim
        };
        statusText = "Đang lưu và reload Hyprland...";
        saveProc.command = ["python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py", "--save", JSON.stringify(payload)];
        saveProc.running = true;
    }

    function resetAll() {
        statusText = "Đang khôi phục mặc định...";
        resetProc.running = true;
    }

    function loadFromJson(text) {
        try {
            const data = JSON.parse(text);
            root.options = data.options || {};
            root.blurAllApps = Boolean(data.blurAllApps);
            root.blurPopupsAll = Boolean(data.blurPopupsAll);
            root.layerIgnoreAlpha = data.layerIgnoreAlpha !== undefined ? Number(data.layerIgnoreAlpha) : 0.20;
            if (data.shellTransparency) root.shellTransparency = data.shellTransparency;
            root.appRules = data.appRules || [];
            root.gestures = data.gestures || [];
            root.keybinds = data.keybinds || [];
            if (data.defaultApps) root.defaultApps = data.defaultApps;
            if (data.anim) root.anim = data.anim;
            root.runningApps = data.runningApps || [];
        } catch (e) {
            console.warn("[HyprTweaks] JSON error:", e);
        }
    }

    FileView {
        id: colorsFile
        path: Quickshell.env("HOME") + "/.local/state/quickshell/user/generated/colors.json"
        blockLoading: true
        onLoaded: {
            try {
                const parsed = JSON.parse(colorsFile.text());
                if (parsed) root.palette = parsed;
            } catch (e) {}
        }
    }

    Process {
        id: readProc
        command: ["python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py", "--read"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.loadFromJson(this.text)
        }
    }

    Process {
        id: clientsProc
        command: ["python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py", "--clients"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.runningApps = JSON.parse(this.text); } catch (e) {}
            }
        }
    }

    Process {
        id: saveProc
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const res = JSON.parse(this.text);
                    if (res.ok) {
                        root.dirty = false;
                        root.statusText = "Đã lưu vào custom/tweaks.lua & reload Hyprland thành công ✓";
                    } else {
                        root.statusText = "Cảnh báo Hyprland: " + res.error;
                    }
                } catch (e) {
                    root.statusText = "Đã lưu & reload Hyprland ✓";
                    root.dirty = false;
                }
            }
        }
    }

    Process {
        id: resetProc
        command: ["python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py", "--reset"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                root.loadFromJson(this.text);
                root.dirty = false;
                root.statusText = "Đã khôi phục mặc định hoàn toàn ✓";
            }
        }
    }

    Process {
        id: setDefaultAppProc
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const res = JSON.parse(this.text);
                    if (res.ok) {
                        if (res.defaultApps) root.defaultApps = res.defaultApps;
                        root.statusText = "Đã đặt \"" + (res.selectedName || "") + "\" làm mặc định ✓";
                    } else {
                        root.statusText = "Lỗi: " + (res.error || "Không đặt được mặc định");
                    }
                } catch (e) {}
            }
        }
    }

    // Reusable Material 3 Switch component
    Component {
        id: m3SwitchComp
        Rectangle {
            id: sw
            property bool checked: false
            signal toggled(bool value)
            implicitWidth: 50
            implicitHeight: 28
            radius: 14
            color: checked
                ? root.colorOf("primary", "#bdc8d3")
                : root.colorOf("surface_container_highest", "#343536")
            border.width: checked ? 0 : 1
            border.color: root.colorOf("outline_variant", "#464748")
            Behavior on color { ColorAnimation { duration: 130 } }

            Rectangle {
                width: sw.checked ? 22 : 16
                height: width
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                x: sw.checked ? (sw.width - width - 3) : 6
                color: sw.checked
                    ? root.colorOf("on_primary", "#27323b")
                    : root.colorOf("on_surface_variant", "#c7c6c7")
                Behavior on x { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: sw.toggled(!sw.checked)
            }
        }
    }

    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "quickshell:hypr-tweaks"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(root.colorOf("scrim", "#000000"), 0.16)
            MouseArea {
                anchors.fill: parent
                onClicked: Qt.quit()
            }
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 1080)
            height: Math.min(parent.height - 70, 740)
            radius: 26
            color: Qt.alpha(root.colorOf("surface_container_low", "#1b1c1d"), 0.92)
            border.width: 1
            border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.65)
            clip: true

            scale: 0.96
            opacity: 0
            Component.onCompleted: {
                scale = 1.0;
                opacity = 1.0;
                card.forceActiveFocus();
            }
            Behavior on scale { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent }
            Keys.onEscapePressed: Qt.quit()

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 14

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    Rectangle {
                        implicitWidth: 42
                        implicitHeight: 42
                        radius: 21
                        color: root.colorOf("primary_container", "#3d4852")
                        Text {
                            anchors.centerIn: parent
                            text: "tune"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 22
                            color: root.colorOf("on_primary_container", "#d9e4f0")
                        }
                    }

                    ColumnLayout {
                        spacing: 1
                        Text {
                            text: "Hyprland Control Center"
                            font.family: "Google Sans Flex"
                            font.pixelSize: 20
                            font.weight: Font.DemiBold
                            color: root.colorOf("on_surface", "#e4e2e3")
                        }
                        Text {
                            text: "Chỉnh sâu Blur từng app, Viền, Cử chỉ Touchpad & Phím tắt • SUPER + ,"
                            font.family: "Google Sans Flex"
                            font.pixelSize: 12
                            color: root.colorOf("on_surface_variant", "#c7c6c7")
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: 38
                        implicitHeight: 38
                        radius: 19
                        color: closeMouse.containsMouse
                            ? root.colorOf("surface_container_highest", "#343536")
                            : root.colorOf("surface_container_high", "#292a2b")
                        Text {
                            anchors.centerIn: parent
                            text: "close"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 20
                            color: root.colorOf("on_surface", "#e4e2e3")
                        }
                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Qt.quit()
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.45)
                }

                // Body
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 18

                    // Left Navigation Rail
                    ColumnLayout {
                        Layout.preferredWidth: 215
                        Layout.minimumWidth: 215
                        Layout.maximumWidth: 215
                        Layout.fillWidth: false
                        Layout.fillHeight: true
                        spacing: 5

                        Repeater {
                            model: root.tabs

                            Rectangle {
                                required property var modelData
                                required property int index
                                property bool active: root.currentTab === index
                                Layout.fillWidth: true
                                Layout.preferredHeight: 42
                                radius: 14
                                color: active
                                    ? root.colorOf("primary_container", "#3d4852")
                                    : (navMouse.containsMouse ? root.colorOf("surface_container_high", "#292a2b") : "transparent")

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 13
                                    anchors.rightMargin: 10
                                    spacing: 10

                                    Text {
                                        text: modelData.icon
                                        font.family: "Material Symbols Rounded"
                                        font.pixelSize: 20
                                        color: active
                                            ? root.colorOf("on_primary_container", "#d9e4f0")
                                            : root.colorOf("on_surface_variant", "#c7c6c7")
                                    }
                                    Text {
                                        text: modelData.name
                                        font.family: "Google Sans Flex"
                                        font.pixelSize: 13
                                        font.weight: active ? Font.DemiBold : Font.Normal
                                        color: active
                                            ? root.colorOf("on_primary_container", "#d9e4f0")
                                            : root.colorOf("on_surface", "#e4e2e3")
                                        Layout.fillWidth: true
                                    }
                                }

                                MouseArea {
                                    id: navMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.currentTab = index;
                                        contentScroll.contentY = 0;
                                        if (index === 1) clientsProc.running = true;
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }

                    // Right Scrollable Content
                    Flickable {
                        id: contentScroll
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: controlsCol.implicitHeight + 16
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        ColumnLayout {
                            id: controlsCol
                            width: contentScroll.width - 10
                            spacing: 10

                            // ===== TAB 0: BLUR — extra card for blurAllApps =====
                            Rectangle {
                                visible: root.currentTab === 0
                                Layout.fillWidth: true
                                implicitHeight: blurAllRow.implicitHeight + 24
                                radius: 16
                                color: root.colorOf("primary_container", "#3d4852")
                                border.width: 1
                                border.color: Qt.alpha(root.colorOf("primary", "#bdc8d3"), 0.35)

                                RowLayout {
                                    id: blurAllRow
                                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 16; rightMargin: 16 }
                                    spacing: 12

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            text: "Cho phép Blur trên tất cả App (Ghi đè no_blur mặc định)"
                                            font.family: "Google Sans Flex"
                                            font.pixelSize: 14
                                            font.weight: Font.DemiBold
                                            color: root.colorOf("on_primary_container", "#d9e4f0")
                                        }
                                        Text {
                                            text: "Mặc định illogical-impulse tắt blur trên mọi cửa sổ. Bật nút này rồi bấm Lưu để mọi app trong suốt đều có kính mờ."
                                            font.family: "Google Sans Flex"
                                            font.pixelSize: 12
                                            color: Qt.alpha(root.colorOf("on_primary_container", "#d9e4f0"), 0.85)
                                            wrapMode: Text.WordWrap
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Loader {
                                        sourceComponent: m3SwitchComp
                                        onLoaded: {
                                            item.checked = Qt.binding(() => root.blurAllApps);
                                            item.toggled.connect((v) => {
                                                root.blurAllApps = v;
                                                root.dirty = true;
                                                root.statusText = "Đã đổi chế độ Blur toàn bộ app • Bấm \"Lưu & Áp dụng\" để có hiệu lực";
                                            });
                                        }
                                    }
                                }
                            }

                            // ===== TAB 0: BLUR MENUS & SUB-POPUPS CARD =====
                            Rectangle {
                                visible: root.currentTab === 0
                                Layout.fillWidth: true
                                implicitHeight: blurPopupsCol.implicitHeight + 26
                                radius: 16
                                color: root.colorOf("secondary_container", "#41474d")
                                border.width: 1
                                border.color: Qt.alpha(root.colorOf("primary", "#bdc8d3"), 0.30)

                                ColumnLayout {
                                    id: blurPopupsCol
                                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                                    spacing: 10

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 12
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            Text {
                                                text: "Blur toàn bộ Menu, Popup phụ & Quickshell Layers"
                                                font.family: "Google Sans Flex"
                                                font.pixelSize: 14
                                                font.weight: Font.DemiBold
                                                color: root.colorOf("on_secondary_container", "#dde3ea")
                                            }
                                            Text {
                                                text: "Bật kính mờ cho menu chuột phải, popup phụ Quickshell, media controls, dock, sidebar & thông báo."
                                                font.family: "Google Sans Flex"
                                                font.pixelSize: 12
                                                color: Qt.alpha(root.colorOf("on_secondary_container", "#dde3ea"), 0.85)
                                                wrapMode: Text.WordWrap
                                                Layout.fillWidth: true
                                            }
                                        }
                                        Loader {
                                            sourceComponent: m3SwitchComp
                                            onLoaded: {
                                                item.checked = Qt.binding(() => root.blurPopupsAll);
                                                item.toggled.connect((v) => {
                                                    root.blurPopupsAll = v;
                                                    if (v) root.setLive("decoration:blur:popups", true);
                                                    root.dirty = true;
                                                    root.statusText = "Đã đổi Blur Menu/Popup phụ • Bấm \"Lưu & Áp dụng\" để có hiệu lực";
                                                });
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10
                                        Text {
                                            text: "Độ trong suốt nền Popup/Sidebar:"
                                            font.family: "Google Sans Flex"
                                            font.pixelSize: 12
                                            color: root.colorOf("on_secondary_container", "#dde3ea")
                                            Layout.preferredWidth: 210
                                        }
                                        Slider {
                                            Layout.fillWidth: true
                                            from: 0.00; to: 0.75; stepSize: 0.02
                                            value: Number(root.shellTransparency.bg)
                                            onMoved: root.setShellTrLive(true, Number(value.toFixed(2)), root.shellTransparency.content)
                                        }
                                        Text {
                                            text: Math.round(Number(root.shellTransparency.bg) * 100) + "%"
                                            font.family: "JetBrains Mono NF"
                                            font.pixelSize: 12
                                            color: root.colorOf("on_secondary_container", "#dde3ea")
                                            Layout.preferredWidth: 38
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10
                                        Text {
                                            text: "Độ trong suốt thẻ bên trong:"
                                            font.family: "Google Sans Flex"
                                            font.pixelSize: 12
                                            color: root.colorOf("on_secondary_container", "#dde3ea")
                                            Layout.preferredWidth: 210
                                        }
                                        Slider {
                                            Layout.fillWidth: true
                                            from: 0.00; to: 0.85; stepSize: 0.02
                                            value: Number(root.shellTransparency.content)
                                            onMoved: root.setShellTrLive(true, root.shellTransparency.bg, Number(value.toFixed(2)))
                                        }
                                        Text {
                                            text: Math.round(Number(root.shellTransparency.content) * 100) + "%"
                                            font.family: "JetBrains Mono NF"
                                            font.pixelSize: 12
                                            color: root.colorOf("on_secondary_container", "#dde3ea")
                                            Layout.preferredWidth: 38
                                        }
                                    }

                                    RowLayout {
                                        visible: root.blurPopupsAll
                                        Layout.fillWidth: true
                                        spacing: 10
                                        Text {
                                            text: "Ngưỡng trong suốt Layer/Popup:"
                                            font.family: "Google Sans Flex"
                                            font.pixelSize: 12
                                            color: root.colorOf("on_secondary_container", "#dde3ea")
                                            Layout.preferredWidth: 210
                                        }
                                        Slider {
                                            Layout.fillWidth: true
                                            from: 0.00; to: 0.85; stepSize: 0.05
                                            value: root.layerIgnoreAlpha
                                            onMoved: {
                                                root.layerIgnoreAlpha = Number(value.toFixed(2));
                                                root.dirty = true;
                                                root.statusText = "Đã chỉnh ngưỡng Blur Popup • Bấm \"Lưu & Áp dụng\" để cập nhật";
                                            }
                                        }
                                        Text {
                                            text: root.layerIgnoreAlpha.toFixed(2)
                                            font.family: "JetBrains Mono NF"
                                            font.pixelSize: 12
                                            color: root.colorOf("on_secondary_container", "#dde3ea")
                                            Layout.preferredWidth: 36
                                        }
                                    }
                                }
                            }

                            // ===== GENERIC OPTION CONTROLS (Tabs 0, 2, 3, 4-top, 6-top) =====
                            Repeater {
                                model: {
                                    if (root.currentTab === 0) return root.tabControls.blur;
                                    if (root.currentTab === 2) return root.tabControls.window;
                                    if (root.currentTab === 3) return root.tabControls.shadow;
                                    if (root.currentTab === 4) return root.tabControls.touchpad;
                                    if (root.currentTab === 6) return root.tabControls.motion;
                                    return [];
                                }

                                Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: optCol.implicitHeight + 22
                                    radius: 16
                                    color: root.colorOf("surface_container", "#1f2021")
                                    border.width: 1
                                    border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.38)

                                    ColumnLayout {
                                        id: optCol
                                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                                        spacing: 8

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 12

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 2
                                                Text {
                                                    text: modelData.label
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 14
                                                    font.weight: Font.Medium
                                                    color: root.colorOf("on_surface", "#e4e2e3")
                                                }
                                                Text {
                                                    text: modelData.desc
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 12
                                                    color: root.colorOf("on_surface_variant", "#c7c6c7")
                                                }
                                            }

                                            Rectangle {
                                                visible: modelData.type === "slider"
                                                implicitWidth: optValText.implicitWidth + 16
                                                implicitHeight: 26
                                                radius: 10
                                                color: root.colorOf("secondary_container", "#41474d")
                                                Text {
                                                    id: optValText
                                                    anchors.centerIn: parent
                                                    text: {
                                                        const v = Number(root.getOpt(modelData.key, modelData.min));
                                                        return modelData.decimals === 0 ? String(Math.round(v)) : v.toFixed(modelData.decimals);
                                                    }
                                                    font.family: "JetBrains Mono NF"
                                                    font.pixelSize: 12
                                                    color: root.colorOf("on_secondary_container", "#dde3ea")
                                                }
                                            }

                                            Loader {
                                                visible: modelData.type === "toggle"
                                                sourceComponent: m3SwitchComp
                                                onLoaded: {
                                                    item.checked = Qt.binding(() => Boolean(root.getOpt(modelData.key, false)));
                                                    item.toggled.connect((v) => root.setLive(modelData.key, v));
                                                }
                                            }
                                        }

                                        Slider {
                                            visible: modelData.type === "slider"
                                            Layout.fillWidth: true
                                            from: modelData.min !== undefined ? modelData.min : 0
                                            to: modelData.max !== undefined ? modelData.max : 10
                                            stepSize: modelData.step !== undefined ? modelData.step : 1
                                            value: Number(root.getOpt(modelData.key, from))
                                            onMoved: root.setLive(modelData.key, value)

                                            background: Rectangle {
                                                x: parent.leftPadding
                                                y: parent.topPadding + parent.availableHeight / 2 - height / 2
                                                width: parent.availableWidth
                                                height: 6
                                                radius: 3
                                                color: root.colorOf("surface_container_highest", "#343536")
                                                Rectangle {
                                                    width: parent.parent.visualPosition * parent.width
                                                    height: parent.height
                                                    radius: 3
                                                    color: root.colorOf("primary", "#bdc8d3")
                                                }
                                            }
                                            handle: Rectangle {
                                                x: parent.leftPadding + parent.visualPosition * (parent.availableWidth - width)
                                                y: parent.topPadding + parent.availableHeight / 2 - height / 2
                                                implicitWidth: 18
                                                implicitHeight: 18
                                                radius: 9
                                                color: root.colorOf("primary", "#bdc8d3")
                                                border.width: 2
                                                border.color: root.colorOf("on_primary", "#27323b")
                                            }
                                        }
                                    }
                                }
                            }

                            // ===== TAB 1: PER-APP BLUR & OPACITY RULES =====
                            ColumnLayout {
                                visible: root.currentTab === 1
                                Layout.fillWidth: true
                                spacing: 12

                                // Add app card + running apps chips
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: addAppCol.implicitHeight + 26
                                    radius: 16
                                    color: root.colorOf("surface_container", "#1f2021")
                                    border.width: 1
                                    border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.45)

                                    ColumnLayout {
                                        id: addAppCol
                                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                                        spacing: 10

                                        Text {
                                            text: "Thêm App để chỉnh Blur & Độ trong suốt riêng"
                                            font.family: "Google Sans Flex"
                                            font.pixelSize: 14
                                            font.weight: Font.DemiBold
                                            color: root.colorOf("on_surface", "#e4e2e3")
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8

                                            Rectangle {
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: 38
                                                radius: 12
                                                color: root.colorOf("surface_container_high", "#292a2b")
                                                border.width: appClassInput.activeFocus ? 2 : 1
                                                border.color: appClassInput.activeFocus
                                                    ? root.colorOf("primary", "#bdc8d3")
                                                    : Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.5)

                                                TextInput {
                                                    id: appClassInput
                                                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                                    verticalAlignment: TextInput.AlignVCenter
                                                    font.family: "JetBrains Mono NF"
                                                    font.pixelSize: 13
                                                    color: root.colorOf("on_surface", "#e4e2e3")
                                                    clip: true
                                                    onAccepted: {
                                                        root.addAppRule(text);
                                                        text = "";
                                                    }
                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: "Nhập class app (vd: kitty, code, firefox, discord, dolphin)..."
                                                        font.family: "Google Sans Flex"
                                                        font.pixelSize: 12
                                                        color: Qt.alpha(root.colorOf("on_surface_variant", "#c7c6c7"), 0.65)
                                                        visible: appClassInput.text.length === 0
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                implicitWidth: 96
                                                implicitHeight: 38
                                                radius: 12
                                                color: root.colorOf("primary", "#bdc8d3")
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "+ Thêm"
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 13
                                                    font.weight: Font.DemiBold
                                                    color: root.colorOf("on_primary", "#27323b")
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        root.addAppRule(appClassInput.text);
                                                        appClassInput.text = "";
                                                    }
                                                }
                                            }
                                        }

                                        // Running apps quick picker
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8
                                            Text {
                                                text: "App đang mở (click để thêm nhanh):"
                                                font.family: "Google Sans Flex"
                                                font.pixelSize: 12
                                                color: root.colorOf("on_surface_variant", "#c7c6c7")
                                            }
                                            Item { Layout.fillWidth: true }
                                            Text {
                                                text: "Làm mới"
                                                font.family: "Google Sans Flex"
                                                font.pixelSize: 12
                                                color: root.colorOf("primary", "#bdc8d3")
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: clientsProc.running = true
                                                }
                                            }
                                        }

                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Repeater {
                                                model: root.runningApps
                                                Rectangle {
                                                    required property string modelData
                                                    height: 28
                                                    width: chipTxt.implicitWidth + 20
                                                    radius: 14
                                                    color: chipMouse.containsMouse
                                                        ? root.colorOf("primary_container", "#3d4852")
                                                        : root.colorOf("surface_container_high", "#292a2b")
                                                    border.width: 1
                                                    border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.5)
                                                    Text {
                                                        id: chipTxt
                                                        anchors.centerIn: parent
                                                        text: "+ " + modelData
                                                        font.family: "JetBrains Mono NF"
                                                        font.pixelSize: 11
                                                        color: root.colorOf("on_surface", "#e4e2e3")
                                                    }
                                                    MouseArea {
                                                        id: chipMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.addAppRule(modelData)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Empty state
                                Rectangle {
                                    visible: root.appRules.length === 0
                                    Layout.fillWidth: true
                                    implicitHeight: 90
                                    radius: 16
                                    color: root.colorOf("surface_container", "#1f2021")
                                    Text {
                                        anchors.centerIn: parent
                                        text: "Chưa có quy tắc riêng nào. Click một app đang mở ở trên để chỉnh Blur theo ý thích!"
                                        font.family: "Google Sans Flex"
                                        font.pixelSize: 13
                                        color: root.colorOf("on_surface_variant", "#c7c6c7")
                                    }
                                }

                                // Existing per-app rule cards
                                Repeater {
                                    model: root.appRules

                                    Rectangle {
                                        required property var modelData
                                        required property int index
                                        property int ruleIndex: index
                                        Layout.fillWidth: true
                                        implicitHeight: ruleCol.implicitHeight + 26
                                        radius: 16
                                        color: root.colorOf("surface_container", "#1f2021")
                                        border.width: 1
                                        border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.45)

                                        ColumnLayout {
                                            id: ruleCol
                                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                                            spacing: 10

                                            // Top row: App class name + Delete
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 10
                                                Text {
                                                    text: "web_asset"
                                                    font.family: "Material Symbols Rounded"
                                                    font.pixelSize: 18
                                                    color: root.colorOf("primary", "#bdc8d3")
                                                }
                                                Text {
                                                    text: modelData.class
                                                    font.family: "JetBrains Mono NF"
                                                    font.pixelSize: 14
                                                    font.weight: Font.DemiBold
                                                    color: root.colorOf("on_surface", "#e4e2e3")
                                                    Layout.fillWidth: true
                                                }

                                                // Float chip
                                                Rectangle {
                                                    height: 26
                                                    width: flTxt.implicitWidth + 16
                                                    radius: 13
                                                    color: modelData.float
                                                        ? root.colorOf("primary_container", "#3d4852")
                                                        : root.colorOf("surface_container_high", "#292a2b")
                                                    Text {
                                                        id: flTxt
                                                        anchors.centerIn: parent
                                                        text: "Float"
                                                        font.family: "Google Sans Flex"
                                                        font.pixelSize: 11
                                                        color: modelData.float
                                                            ? root.colorOf("on_primary_container", "#d9e4f0")
                                                            : root.colorOf("on_surface_variant", "#c7c6c7")
                                                    }
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.updateAppRule(ruleIndex, "float", !modelData.float)
                                                    }
                                                }

                                                // No Dim chip
                                                Rectangle {
                                                    height: 26
                                                    width: ndTxt.implicitWidth + 16
                                                    radius: 13
                                                    color: modelData.noDim
                                                        ? root.colorOf("primary_container", "#3d4852")
                                                        : root.colorOf("surface_container_high", "#292a2b")
                                                    Text {
                                                        id: ndTxt
                                                        anchors.centerIn: parent
                                                        text: "Không tối nền"
                                                        font.family: "Google Sans Flex"
                                                        font.pixelSize: 11
                                                        color: modelData.noDim
                                                            ? root.colorOf("on_primary_container", "#d9e4f0")
                                                            : root.colorOf("on_surface_variant", "#c7c6c7")
                                                    }
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.updateAppRule(ruleIndex, "noDim", !modelData.noDim)
                                                    }
                                                }

                                                // Delete button
                                                Rectangle {
                                                    implicitWidth: 28
                                                    implicitHeight: 28
                                                    radius: 14
                                                    color: delAppMouse.containsMouse
                                                        ? root.colorOf("error_container", "#93000a")
                                                        : "transparent"
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: "delete"
                                                        font.family: "Material Symbols Rounded"
                                                        font.pixelSize: 17
                                                        color: root.colorOf("error", "#ffb4ab")
                                                    }
                                                    MouseArea {
                                                        id: delAppMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.removeAppRule(ruleIndex)
                                                    }
                                                }
                                            }

                                            // Blur mode selector pills
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                Repeater {
                                                    model: root.blurModes
                                                    Rectangle {
                                                        required property var modelData
                                                        property bool selected: root.appRules[ruleIndex] && root.appRules[ruleIndex].blurMode === modelData.id
                                                        Layout.fillWidth: true
                                                        height: 32
                                                        radius: 10
                                                        color: selected
                                                            ? root.colorOf("primary_container", "#3d4852")
                                                            : root.colorOf("surface_container_high", "#292a2b")
                                                        border.width: selected ? 1 : 0
                                                        border.color: root.colorOf("primary", "#bdc8d3")

                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: modelData.label
                                                            font.family: "Google Sans Flex"
                                                            font.pixelSize: 12
                                                            font.weight: selected ? Font.DemiBold : Font.Normal
                                                            color: selected
                                                                ? root.colorOf("on_primary_container", "#d9e4f0")
                                                                : root.colorOf("on_surface_variant", "#c7c6c7")
                                                        }
                                                        MouseArea {
                                                            anchors.fill: parent
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: root.updateAppRule(ruleIndex, "blurMode", modelData.id)
                                                        }
                                                    }
                                                }
                                            }

                                            // Active opacity slider (shown when blurMode == "both")
                                            RowLayout {
                                                visible: modelData.blurMode === "both"
                                                Layout.fillWidth: true
                                                spacing: 10
                                                Text {
                                                    text: "Độ rõ khi đang focus:"
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 12
                                                    color: root.colorOf("on_surface_variant", "#c7c6c7")
                                                    Layout.preferredWidth: 160
                                                }
                                                Slider {
                                                    Layout.fillWidth: true
                                                    from: 0.50; to: 1.00; stepSize: 0.02
                                                    value: Number(modelData.activeOpacity)
                                                    onMoved: root.updateAppRule(ruleIndex, "activeOpacity", Number(value.toFixed(2)))
                                                }
                                                Text {
                                                    text: Number(modelData.activeOpacity).toFixed(2)
                                                    font.family: "JetBrains Mono NF"
                                                    font.pixelSize: 12
                                                    color: root.colorOf("primary", "#bdc8d3")
                                                    Layout.preferredWidth: 36
                                                }
                                            }

                                            // Inactive opacity slider (shown when blurMode == "both" or "inactive")
                                            RowLayout {
                                                visible: modelData.blurMode === "both" || modelData.blurMode === "inactive"
                                                Layout.fillWidth: true
                                                spacing: 10
                                                Text {
                                                    text: "Độ rõ khi không focus:"
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 12
                                                    color: root.colorOf("on_surface_variant", "#c7c6c7")
                                                    Layout.preferredWidth: 160
                                                }
                                                Slider {
                                                    Layout.fillWidth: true
                                                    from: 0.50; to: 1.00; stepSize: 0.02
                                                    value: Number(modelData.inactiveOpacity)
                                                    onMoved: root.updateAppRule(ruleIndex, "inactiveOpacity", Number(value.toFixed(2)))
                                                }
                                                Text {
                                                    text: Number(modelData.inactiveOpacity).toFixed(2)
                                                    font.family: "JetBrains Mono NF"
                                                    font.pixelSize: 12
                                                    color: root.colorOf("primary", "#bdc8d3")
                                                    Layout.preferredWidth: 36
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // ===== TAB 4 (bottom): TOUCHPAD GESTURES EDITOR =====
                            ColumnLayout {
                                visible: root.currentTab === 4
                                Layout.fillWidth: true
                                Layout.topMargin: 8
                                spacing: 10

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Cử chỉ vuốt Touchpad (hl.gesture)"
                                        font.family: "Google Sans Flex"
                                        font.pixelSize: 15
                                        font.weight: Font.DemiBold
                                        color: root.colorOf("primary", "#bdc8d3")
                                        Layout.fillWidth: true
                                    }
                                    Rectangle {
                                        implicitWidth: 116
                                        implicitHeight: 32
                                        radius: 16
                                        color: root.colorOf("primary_container", "#3d4852")
                                        Text {
                                            anchors.centerIn: parent
                                            text: "+ Thêm cử chỉ"
                                            font.family: "Google Sans Flex"
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: root.colorOf("on_primary_container", "#d9e4f0")
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.addGesture()
                                        }
                                    }
                                }

                                Repeater {
                                    model: root.gestures

                                    Rectangle {
                                        required property var modelData
                                        required property int index
                                        property int gIdx: index
                                        Layout.fillWidth: true
                                        implicitHeight: gRow.implicitHeight + 22
                                        radius: 14
                                        color: root.colorOf("surface_container", "#1f2021")
                                        border.width: 1
                                        border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.4)

                                        RowLayout {
                                            id: gRow
                                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 12 }
                                            spacing: 8

                                            // Finger count toggle (3 / 4)
                                            Rectangle {
                                                implicitWidth: 74
                                                implicitHeight: 32
                                                radius: 10
                                                color: root.colorOf("secondary_container", "#41474d")
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: modelData.fingers + " ngón"
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 12
                                                    font.weight: Font.DemiBold
                                                    color: root.colorOf("on_secondary_container", "#dde3ea")
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.updateGesture(gIdx, "fingers", modelData.fingers === 3 ? 4 : 3)
                                                }
                                            }

                                            // Direction cycle button
                                            Rectangle {
                                                implicitWidth: 112
                                                implicitHeight: 32
                                                radius: 10
                                                color: root.colorOf("surface_container_high", "#292a2b")
                                                border.width: 1
                                                border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.5)
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: modelData.direction
                                                    font.family: "JetBrains Mono NF"
                                                    font.pixelSize: 12
                                                    color: root.colorOf("on_surface", "#e4e2e3")
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        const dirs = root.gestureDirections;
                                                        const cur = dirs.indexOf(modelData.direction);
                                                        root.updateGesture(gIdx, "direction", dirs[(cur + 1) % dirs.length]);
                                                    }
                                                }
                                            }

                                            Text {
                                                text: "→"
                                                font.pixelSize: 14
                                                color: root.colorOf("on_surface_variant", "#c7c6c7")
                                            }

                                            // Action cycle button
                                            Rectangle {
                                                Layout.fillWidth: true
                                                implicitHeight: 32
                                                radius: 10
                                                color: root.colorOf("primary_container", "#3d4852")
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: {
                                                        for (let i = 0; i < root.gestureActions.length; i++) {
                                                            if (root.gestureActions[i].id === modelData.action) return root.gestureActions[i].label;
                                                        }
                                                        return modelData.action;
                                                    }
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 12
                                                    font.weight: Font.Medium
                                                    color: root.colorOf("on_primary_container", "#d9e4f0")
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        const acts = root.gestureActions;
                                                        let cur = 0;
                                                        for (let i = 0; i < acts.length; i++) {
                                                            if (acts[i].id === modelData.action) { cur = i; break; }
                                                        }
                                                        root.updateGesture(gIdx, "action", acts[(cur + 1) % acts.length].id);
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                implicitWidth: 28
                                                implicitHeight: 28
                                                radius: 14
                                                color: "transparent"
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "delete"
                                                    font.family: "Material Symbols Rounded"
                                                    font.pixelSize: 17
                                                    color: root.colorOf("error", "#ffb4ab")
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.removeGesture(gIdx)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // ===== TAB 5: KEYBINDS EDITOR =====
                            ColumnLayout {
                                visible: root.currentTab === 5
                                Layout.fillWidth: true
                                spacing: 12

                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: addKbCol.implicitHeight + 28
                                    radius: 16
                                    color: root.colorOf("surface_container", "#1f2021")
                                    border.width: 1
                                    border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.45)

                                    ColumnLayout {
                                        id: addKbCol
                                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                                        spacing: 10

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text {
                                                text: "Tạo Phím tắt mới"
                                                font.family: "Google Sans Flex"
                                                font.pixelSize: 14
                                                font.weight: Font.DemiBold
                                                color: root.colorOf("on_surface", "#e4e2e3")
                                                Layout.fillWidth: true
                                            }
                                            Rectangle {
                                                implicitWidth: 148
                                                implicitHeight: 30
                                                radius: 15
                                                color: root.colorOf("surface_container_high", "#292a2b")
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "Xem bảng phím tắt"
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 12
                                                    color: root.colorOf("primary", "#bdc8d3")
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/scripts/keybinds_cheatsheet.py"])
                                                }
                                            }
                                        }

                                        // Modifiers + Key input
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Repeater {
                                                model: [
                                                    { label: "SUPER", prop: "kbSuper" },
                                                    { label: "CTRL",  prop: "kbCtrl" },
                                                    { label: "ALT",   prop: "kbAlt" },
                                                    { label: "SHIFT", prop: "kbShift" }
                                                ]
                                                Rectangle {
                                                    required property var modelData
                                                    property bool on: root[modelData.prop]
                                                    implicitWidth: 66
                                                    implicitHeight: 36
                                                    radius: 10
                                                    color: on
                                                        ? root.colorOf("primary_container", "#3d4852")
                                                        : root.colorOf("surface_container_high", "#292a2b")
                                                    border.width: on ? 1 : 0
                                                    border.color: root.colorOf("primary", "#bdc8d3")
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: modelData.label
                                                        font.family: "JetBrains Mono NF"
                                                        font.pixelSize: 11
                                                        font.weight: Font.DemiBold
                                                        color: on
                                                            ? root.colorOf("on_primary_container", "#d9e4f0")
                                                            : root.colorOf("on_surface_variant", "#c7c6c7")
                                                    }
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root[modelData.prop] = !root[modelData.prop]
                                                    }
                                                }
                                            }

                                            Text { text: "+"; color: root.colorOf("on_surface_variant", "#c7c6c7") }

                                            Rectangle {
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: 36
                                                radius: 10
                                                color: root.colorOf("surface_container_high", "#292a2b")
                                                border.width: 1
                                                border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.5)
                                                TextInput {
                                                    id: kbKeyInput
                                                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                                    verticalAlignment: TextInput.AlignVCenter
                                                    font.family: "JetBrains Mono NF"
                                                    font.pixelSize: 13
                                                    color: root.colorOf("on_surface", "#e4e2e3")
                                                    clip: true
                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: "Phím (vd: Y, F2, Space)"
                                                        font.family: "Google Sans Flex"
                                                        font.pixelSize: 12
                                                        color: Qt.alpha(root.colorOf("on_surface_variant", "#c7c6c7"), 0.65)
                                                        visible: kbKeyInput.text.length === 0
                                                    }
                                                }
                                            }
                                        }

                                        // Action type selector
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Repeater {
                                                model: root.keybindActionTypes
                                                Rectangle {
                                                    required property var modelData
                                                    property bool sel: root.kbActionType === modelData.id
                                                    Layout.fillWidth: true
                                                    height: 30
                                                    radius: 9
                                                    color: sel
                                                        ? root.colorOf("primary_container", "#3d4852")
                                                        : root.colorOf("surface_container_high", "#292a2b")
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: modelData.label
                                                        font.family: "Google Sans Flex"
                                                        font.pixelSize: 11
                                                        color: sel
                                                            ? root.colorOf("on_primary_container", "#d9e4f0")
                                                            : root.colorOf("on_surface_variant", "#c7c6c7")
                                                    }
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.kbActionType = modelData.id
                                                    }
                                                }
                                            }
                                        }

                                        // Command/Arg + Description + Add button
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8

                                            Rectangle {
                                                visible: root.kbActionType === "exec" || root.kbActionType === "workspace"
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: 36
                                                radius: 10
                                                color: root.colorOf("surface_container_high", "#292a2b")
                                                border.width: 1
                                                border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.5)
                                                TextInput {
                                                    id: kbArgInput
                                                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                                    verticalAlignment: TextInput.AlignVCenter
                                                    font.family: "JetBrains Mono NF"
                                                    font.pixelSize: 12
                                                    color: root.colorOf("on_surface", "#e4e2e3")
                                                    clip: true
                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: root.kbActionType === "workspace" ? "Số workspace (vd: 5, +1)" : "Lệnh (vd: discord, kitty, firefox)"
                                                        font.family: "Google Sans Flex"
                                                        font.pixelSize: 12
                                                        color: Qt.alpha(root.colorOf("on_surface_variant", "#c7c6c7"), 0.65)
                                                        visible: kbArgInput.text.length === 0
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                Layout.preferredWidth: 190
                                                Layout.preferredHeight: 36
                                                radius: 10
                                                color: root.colorOf("surface_container_high", "#292a2b")
                                                border.width: 1
                                                border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.5)
                                                TextInput {
                                                    id: kbDescInput
                                                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                                    verticalAlignment: TextInput.AlignVCenter
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 12
                                                    color: root.colorOf("on_surface", "#e4e2e3")
                                                    clip: true
                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: "Mô tả (tùy chọn)"
                                                        font.family: "Google Sans Flex"
                                                        font.pixelSize: 12
                                                        color: Qt.alpha(root.colorOf("on_surface_variant", "#c7c6c7"), 0.65)
                                                        visible: kbDescInput.text.length === 0
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                implicitWidth: 92
                                                implicitHeight: 36
                                                radius: 10
                                                color: root.colorOf("primary", "#bdc8d3")
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "+ Thêm"
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 13
                                                    font.weight: Font.DemiBold
                                                    color: root.colorOf("on_primary", "#27323b")
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        if (root.addKeybind(kbKeyInput.text, kbArgInput.text, kbDescInput.text)) {
                                                            kbKeyInput.text = "";
                                                            kbArgInput.text = "";
                                                            kbDescInput.text = "";
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // List of custom keybinds
                                Rectangle {
                                    visible: root.keybinds.length === 0
                                    Layout.fillWidth: true
                                    implicitHeight: 74
                                    radius: 16
                                    color: root.colorOf("surface_container", "#1f2021")
                                    Text {
                                        anchors.centerIn: parent
                                        text: "Chưa có phím tắt tùy chỉnh nào được tạo bằng app."
                                        font.family: "Google Sans Flex"
                                        font.pixelSize: 13
                                        color: root.colorOf("on_surface_variant", "#c7c6c7")
                                    }
                                }

                                Repeater {
                                    model: root.keybinds
                                    Rectangle {
                                        required property var modelData
                                        required property int index
                                        property int kbIdx: index
                                        Layout.fillWidth: true
                                        implicitHeight: 52
                                        radius: 14
                                        color: root.colorOf("surface_container", "#1f2021")
                                        border.width: 1
                                        border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.4)

                                        RowLayout {
                                            anchors { fill: parent; leftMargin: 14; rightMargin: 12 }
                                            spacing: 12

                                            Rectangle {
                                                implicitWidth: kbComboTxt.implicitWidth + 18
                                                implicitHeight: 28
                                                radius: 8
                                                color: root.colorOf("primary_container", "#3d4852")
                                                Text {
                                                    id: kbComboTxt
                                                    anchors.centerIn: parent
                                                    text: modelData.mods ? (modelData.mods + " + " + modelData.key) : modelData.key
                                                    font.family: "JetBrains Mono NF"
                                                    font.pixelSize: 12
                                                    color: root.colorOf("on_primary_container", "#d9e4f0")
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 1
                                                Text {
                                                    text: modelData.desc
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 13
                                                    color: root.colorOf("on_surface", "#e4e2e3")
                                                }
                                                Text {
                                                    text: modelData.actionType + (modelData.arg ? (": " + modelData.arg) : "")
                                                    font.family: "JetBrains Mono NF"
                                                    font.pixelSize: 11
                                                    color: root.colorOf("on_surface_variant", "#c7c6c7")
                                                }
                                            }

                                            Rectangle {
                                                implicitWidth: 28
                                                implicitHeight: 28
                                                radius: 14
                                                color: "transparent"
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "delete"
                                                    font.family: "Material Symbols Rounded"
                                                    font.pixelSize: 17
                                                    color: root.colorOf("error", "#ffb4ab")
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.removeKeybind(kbIdx)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // ===== TAB 6 (middle): ANIMATION SPEEDS =====
                            Text {
                                visible: root.currentTab === 6
                                Layout.topMargin: 6
                                text: "Tốc độ & Kiểu Animation (Số càng nhỏ = Càng nhanh)"
                                font.family: "Google Sans Flex"
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                                color: root.colorOf("primary", "#bdc8d3")
                            }

                            Repeater {
                                model: root.currentTab === 6 ? root.animControls : []
                                Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: animCol.implicitHeight + 22
                                    radius: 16
                                    color: root.colorOf("surface_container", "#1f2021")
                                    border.width: 1
                                    border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.38)

                                    ColumnLayout {
                                        id: animCol
                                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                                        spacing: 8

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 12
                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 2
                                                Text {
                                                    text: modelData.label
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 14
                                                    font.weight: Font.Medium
                                                    color: root.colorOf("on_surface", "#e4e2e3")
                                                }
                                                Text {
                                                    text: modelData.desc
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 12
                                                    color: root.colorOf("on_surface_variant", "#c7c6c7")
                                                }
                                            }
                                            Rectangle {
                                                implicitWidth: animValTxt.implicitWidth + 16
                                                implicitHeight: 26
                                                radius: 10
                                                color: root.colorOf("secondary_container", "#41474d")
                                                Text {
                                                    id: animValTxt
                                                    anchors.centerIn: parent
                                                    text: Number(root.anim[modelData.field] !== undefined ? root.anim[modelData.field] : modelData.min).toFixed(1)
                                                    font.family: "JetBrains Mono NF"
                                                    font.pixelSize: 12
                                                    color: root.colorOf("on_secondary_container", "#dde3ea")
                                                }
                                            }
                                        }

                                        Slider {
                                            Layout.fillWidth: true
                                            from: modelData.min; to: modelData.max; stepSize: modelData.step
                                            value: Number(root.anim[modelData.field] !== undefined ? root.anim[modelData.field] : modelData.min)
                                            onMoved: root.setAnimLive(modelData.field, Number(value.toFixed(1)))

                                            background: Rectangle {
                                                x: parent.leftPadding
                                                y: parent.topPadding + parent.availableHeight / 2 - height / 2
                                                width: parent.availableWidth
                                                height: 6
                                                radius: 3
                                                color: root.colorOf("surface_container_highest", "#343536")
                                                Rectangle {
                                                    width: parent.parent.visualPosition * parent.width
                                                    height: parent.height
                                                    radius: 3
                                                    color: root.colorOf("primary", "#bdc8d3")
                                                }
                                            }
                                            handle: Rectangle {
                                                x: parent.leftPadding + parent.visualPosition * (parent.availableWidth - width)
                                                y: parent.topPadding + parent.availableHeight / 2 - height / 2
                                                implicitWidth: 18
                                                implicitHeight: 18
                                                radius: 9
                                                color: root.colorOf("primary", "#bdc8d3")
                                                border.width: 2
                                                border.color: root.colorOf("on_primary", "#27323b")
                                            }
                                        }
                                    }
                                }
                            }

                            // Workspace transition style selector
                            Rectangle {
                                visible: root.currentTab === 6
                                Layout.fillWidth: true
                                implicitHeight: wsStyleCol.implicitHeight + 24
                                radius: 16
                                color: root.colorOf("surface_container", "#1f2021")
                                border.width: 1
                                border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.38)

                                ColumnLayout {
                                    id: wsStyleCol
                                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                                    spacing: 8
                                    Text {
                                        text: "Kiểu hiệu ứng chuyển Workspace"
                                        font.family: "Google Sans Flex"
                                        font.pixelSize: 14
                                        font.weight: Font.Medium
                                        color: root.colorOf("on_surface", "#e4e2e3")
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Repeater {
                                            model: root.workspaceStyles
                                            Rectangle {
                                                required property var modelData
                                                property bool sel: root.anim.workspaceStyle === modelData.id
                                                Layout.fillWidth: true
                                                height: 32
                                                radius: 10
                                                color: sel
                                                    ? root.colorOf("primary_container", "#3d4852")
                                                    : root.colorOf("surface_container_high", "#292a2b")
                                                border.width: sel ? 1 : 0
                                                border.color: root.colorOf("primary", "#bdc8d3")
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: modelData.label
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 11
                                                    color: sel
                                                        ? root.colorOf("on_primary_container", "#d9e4f0")
                                                        : root.colorOf("on_surface_variant", "#c7c6c7")
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.setAnimLive("workspaceStyle", modelData.id)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // ===== TAB 6 (bottom): PRESETS =====
                            Text {
                                visible: root.currentTab === 6
                                Layout.topMargin: 8
                                text: "Presets nhanh 1 chạm"
                                font.family: "Google Sans Flex"
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                                color: root.colorOf("primary", "#bdc8d3")
                            }

                            Repeater {
                                model: root.currentTab === 6 ? root.presets : []
                                Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: presetRow.implicitHeight + 26
                                    radius: 16
                                    color: presetHover.containsMouse
                                        ? root.colorOf("surface_container_high", "#292a2b")
                                        : root.colorOf("surface_container", "#1f2021")
                                    border.width: 1
                                    border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.45)

                                    RowLayout {
                                        id: presetRow
                                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 16; rightMargin: 16 }
                                        spacing: 14

                                        Rectangle {
                                            implicitWidth: 42
                                            implicitHeight: 42
                                            radius: 14
                                            color: root.colorOf("primary_container", "#3d4852")
                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.icon
                                                font.family: "Material Symbols Rounded"
                                                font.pixelSize: 22
                                                color: root.colorOf("on_primary_container", "#d9e4f0")
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            Text {
                                                text: modelData.name
                                                font.family: "Google Sans Flex"
                                                font.pixelSize: 14
                                                font.weight: Font.DemiBold
                                                color: root.colorOf("on_surface", "#e4e2e3")
                                            }
                                            Text {
                                                text: modelData.desc
                                                font.family: "Google Sans Flex"
                                                font.pixelSize: 12
                                                color: root.colorOf("on_surface_variant", "#c7c6c7")
                                                wrapMode: Text.WordWrap
                                                Layout.fillWidth: true
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 84
                                            implicitHeight: 34
                                            radius: 17
                                            color: root.colorOf("primary_container", "#3d4852")
                                            Text {
                                                anchors.centerIn: parent
                                                text: "Áp dụng"
                                                font.family: "Google Sans Flex"
                                                font.pixelSize: 13
                                                font.weight: Font.Medium
                                                color: root.colorOf("on_primary_container", "#d9e4f0")
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: presetHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.applyPreset(modelData)
                                    }
                                }
                            }

                            // ===== TAB 7: DEFAULT APPS =====
                            ColumnLayout {
                                visible: root.currentTab === 7
                                Layout.fillWidth: true
                                spacing: 12

                                Text {
                                    text: "Chọn ứng dụng mặc định (tự đồng bộ cả hệ thống xdg-mime lẫn phím tắt Hyprland)"
                                    font.family: "Google Sans Flex"
                                    font.pixelSize: 13
                                    color: root.colorOf("on_surface_variant", "#c7c6c7")
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }

                                Repeater {
                                    model: root.currentTab === 7 ? root.defaultApps : []

                                    Rectangle {
                                        required property var modelData
                                        property string catId: modelData.id
                                        property string currentDesktop: modelData.current || ""
                                        Layout.fillWidth: true
                                        implicitHeight: defCatCol.implicitHeight + 26
                                        radius: 16
                                        color: root.colorOf("surface_container", "#1f2021")
                                        border.width: 1
                                        border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.42)

                                        ColumnLayout {
                                            id: defCatCol
                                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                                            spacing: 10

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 10
                                                Text {
                                                    text: modelData.icon
                                                    font.family: "Material Symbols Rounded"
                                                    font.pixelSize: 20
                                                    color: root.colorOf("primary", "#bdc8d3")
                                                }
                                                Text {
                                                    text: modelData.label
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 14
                                                    font.weight: Font.DemiBold
                                                    color: root.colorOf("on_surface", "#e4e2e3")
                                                    Layout.fillWidth: true
                                                }
                                            }

                                            Flow {
                                                Layout.fillWidth: true
                                                spacing: 8
                                                Repeater {
                                                    model: modelData.options || []
                                                    Rectangle {
                                                        required property var modelData
                                                        property bool selected: currentDesktop === modelData.desktop
                                                        height: 36
                                                        width: optInnerRow.implicitWidth + 24
                                                        radius: 12
                                                        color: selected
                                                            ? root.colorOf("primary_container", "#3d4852")
                                                            : (optMouse.containsMouse
                                                                ? root.colorOf("surface_container_highest", "#343536")
                                                                : root.colorOf("surface_container_high", "#292a2b"))
                                                        border.width: selected ? 2 : 1
                                                        border.color: selected
                                                            ? root.colorOf("primary", "#bdc8d3")
                                                            : Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.45)

                                                        RowLayout {
                                                            id: optInnerRow
                                                            anchors.centerIn: parent
                                                            spacing: 6
                                                            Text {
                                                                visible: selected
                                                                text: "check_circle"
                                                                font.family: "Material Symbols Rounded"
                                                                font.pixelSize: 16
                                                                color: root.colorOf("on_primary_container", "#d9e4f0")
                                                            }
                                                            Text {
                                                                text: modelData.name
                                                                font.family: "Google Sans Flex"
                                                                font.pixelSize: 13
                                                                font.weight: selected ? Font.DemiBold : Font.Normal
                                                                color: selected
                                                                    ? root.colorOf("on_primary_container", "#d9e4f0")
                                                                    : root.colorOf("on_surface", "#e4e2e3")
                                                            }
                                                        }
                                                        MouseArea {
                                                            id: optMouse
                                                            anchors.fill: parent
                                                            hoverEnabled: true
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: root.setDefaultApp(catId, modelData.desktop)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.45)
                }

                // Bottom Action Bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Text {
                        text: root.statusText
                        font.family: "Google Sans Flex"
                        font.pixelSize: 12
                        color: root.dirty
                            ? root.colorOf("primary", "#bdc8d3")
                            : root.colorOf("on_surface_variant", "#c7c6c7")
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        implicitWidth: resetRow.implicitWidth + 24
                        implicitHeight: 38
                        radius: 19
                        color: resetMouse.containsMouse
                            ? root.colorOf("surface_container_highest", "#343536")
                            : root.colorOf("surface_container_high", "#292a2b")
                        border.width: 1
                        border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.6)

                        RowLayout {
                            id: resetRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                text: "restart_alt"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 18
                                color: root.colorOf("on_surface", "#e4e2e3")
                            }
                            Text {
                                text: "Mặc định"
                                font.family: "Google Sans Flex"
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                color: root.colorOf("on_surface", "#e4e2e3")
                            }
                        }
                        MouseArea {
                            id: resetMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.resetAll()
                        }
                    }

                    Rectangle {
                        implicitWidth: saveRow.implicitWidth + 28
                        implicitHeight: 38
                        radius: 19
                        color: saveMouse.containsMouse
                            ? Qt.lighter(root.colorOf("primary", "#bdc8d3"), 1.06)
                            : root.colorOf("primary", "#bdc8d3")

                        RowLayout {
                            id: saveRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                text: "save"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 18
                                color: root.colorOf("on_primary", "#27323b")
                            }
                            Text {
                                text: "Lưu & Áp dụng"
                                font.family: "Google Sans Flex"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                color: root.colorOf("on_primary", "#27323b")
                            }
                        }
                        MouseArea {
                            id: saveMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.saveAll()
                        }
                    }
                }
            }
        }
    }
}
