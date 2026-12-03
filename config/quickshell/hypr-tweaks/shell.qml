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
        scrim: "#000000"
    })

    property var values: ({})
    property bool loaded: false
    property bool dirty: false
    property string statusText: "Thay đổi áp dụng trực tiếp • Bấm Lưu để giữ sau khi khởi động lại"
    property int currentTab: 0

    readonly property var tabs: [
        { id: "blur",       name: "Blur & Kính mờ",   icon: "blur_on" },
        { id: "window",     name: "Cửa sổ & Viền",    icon: "rounded_corner" },
        { id: "shadow",     name: "Bóng & Làm tối",   icon: "contrast" },
        { id: "motion",     name: "Hiệu ứng & Chuột", icon: "animation" },
        { id: "presets",    name: "Presets nhanh",    icon: "auto_awesome" }
    ]

    readonly property var tabControls: ({
        blur: [
            { type: "toggle", key: "decoration:blur:enabled",    label: "Bật hiệu ứng Blur",       desc: "Làm mờ nền phía sau các cửa sổ trong suốt" },
            { type: "slider", key: "decoration:blur:size",       label: "Độ rộng mờ (Size)",       desc: "Bán kính làm mờ nền", min: 1, max: 25, step: 1, decimals: 0 },
            { type: "slider", key: "decoration:blur:passes",     label: "Số lớp mờ (Passes)",      desc: "Càng cao càng mịn (tốn GPU hơn)", min: 1, max: 6, step: 1, decimals: 0 },
            { type: "slider", key: "decoration:blur:noise",      label: "Độ hạt kính (Noise)",     desc: "Tạo hiệu ứng kính nhám nhẹ", min: 0.0, max: 0.20, step: 0.01, decimals: 2 },
            { type: "slider", key: "decoration:blur:contrast",   label: "Độ tương phản (Contrast)",desc: "Tương phản nền phía sau blur", min: 0.50, max: 2.00, step: 0.02, decimals: 2 },
            { type: "slider", key: "decoration:blur:brightness", label: "Độ sáng (Brightness)",    desc: "Độ sáng lớp kính mờ", min: 0.50, max: 2.00, step: 0.02, decimals: 2 },
            { type: "slider", key: "decoration:blur:vibrancy",   label: "Độ rực màu (Vibrancy)",   desc: "Tăng độ bão hòa màu qua lớp blur", min: 0.0, max: 1.0, step: 0.05, decimals: 2 },
            { type: "toggle", key: "decoration:blur:xray",       label: "X-Ray Blur",              desc: "Nhìn xuyên thẳng xuống hình nền (tiết kiệm GPU)" },
            { type: "toggle", key: "decoration:blur:popups",     label: "Làm mờ Popups / Menu",    desc: "Áp dụng blur cho menu chuột phải & popup" }
        ],
        window: [
            { type: "slider", key: "decoration:rounding",         label: "Bo góc cửa sổ (Rounding)",     desc: "Độ bo tròn 4 góc cửa sổ (px)", min: 0, max: 36, step: 1, decimals: 0 },
            { type: "slider", key: "decoration:rounding_power",   label: "Độ cong Squircle",             desc: "2.0 = tròn chuẩn, 3.0–4.0 = kiểu macOS/iOS", min: 1.5, max: 5.0, step: 0.1, decimals: 1 },
            { type: "slider", key: "general:gaps_in",             label: "Khoảng cách trong (Gaps In)",  desc: "Khoảng hở giữa các cửa sổ", min: 0, max: 24, step: 1, decimals: 0 },
            { type: "slider", key: "general:gaps_out",            label: "Khoảng cách ngoài (Gaps Out)", desc: "Khoảng hở với viền màn hình", min: 0, max: 36, step: 1, decimals: 0 },
            { type: "slider", key: "general:border_size",         label: "Độ dày viền (Border Size)",    desc: "0 để ẩn hoàn toàn viền cửa sổ", min: 0, max: 6, step: 1, decimals: 0 },
            { type: "slider", key: "decoration:active_opacity",   label: "Độ mờ cửa sổ đang chọn",       desc: "1.00 = đặc hoàn toàn, <1.00 = xuyên thấu", min: 0.60, max: 1.00, step: 0.02, decimals: 2 },
            { type: "slider", key: "decoration:inactive_opacity", label: "Độ mờ cửa sổ nền",             desc: "Độ trong suốt của các cửa sổ không focus", min: 0.55, max: 1.00, step: 0.02, decimals: 2 }
        ],
        shadow: [
            { type: "toggle", key: "decoration:shadow:enabled",      label: "Bật đổ bóng cửa sổ",      desc: "Tạo chiều sâu nổi cho cửa sổ" },
            { type: "slider", key: "decoration:shadow:range",        label: "Độ lan bóng (Range)",     desc: "Kích thước vùng đổ bóng", min: 0, max: 60, step: 2, decimals: 0 },
            { type: "slider", key: "decoration:shadow:render_power", label: "Độ gắt bóng (Power)",     desc: "1 = mềm tỏa rộng, 4 = sắc gọn", min: 1, max: 4, step: 1, decimals: 0 },
            { type: "toggle", key: "decoration:dim_inactive",        label: "Làm tối cửa sổ nền",      desc: "Giảm sáng nhẹ các cửa sổ không focus" },
            { type: "slider", key: "decoration:dim_strength",        label: "Mức làm tối cửa sổ nền",  desc: "Cường độ phủ tối khi không focus", min: 0.0, max: 0.50, step: 0.02, decimals: 2 },
            { type: "slider", key: "decoration:dim_special",         label: "Mức làm tối Scratchpad",  desc: "Làm tối nền khi mở workspace đặc biệt", min: 0.0, max: 0.80, step: 0.05, decimals: 2 }
        ],
        motion: [
            { type: "toggle", key: "animations:enabled",            label: "Bật hiệu ứng Animations",   desc: "Tắt để phản hồi tức thì và tiết kiệm pin" },
            { type: "slider", key: "input:sensitivity",             label: "Tốc độ chuột (Sensitivity)",desc: "Từ -1.0 (chậm) đến 1.0 (nhanh)", min: -1.0, max: 1.0, step: 0.05, decimals: 2 },
            { type: "slider", key: "input:touchpad:scroll_factor",  label: "Tốc độ cuộn Touchpad",      desc: "Hệ số nhân tốc độ cuộn 2 ngón", min: 0.2, max: 2.5, step: 0.1, decimals: 1 },
            { type: "slider", key: "cursor:zoom_factor",            label: "Phóng to màn hình (Zoom)",  desc: "Phóng to tạm quanh con trỏ (không lưu khi reboot)", min: 1.0, max: 3.0, step: 0.1, decimals: 1 },
            { type: "toggle", key: "general:allow_tearing",         label: "Allow Tearing (Gaming)",    desc: "Giảm độ trễ khung hình khi chơi game fullscreen" }
        ]
    })

    readonly property var presets: [
        {
            name: "macOS Glass",
            icon: "blur_circular",
            desc: "Kính mờ sâu, góc squircle mềm, cửa sổ nền hơi trong suốt cực sang.",
            values: {
                "decoration:blur:enabled": true, "decoration:blur:size": 12, "decoration:blur:passes": 4,
                "decoration:blur:noise": 0.04, "decoration:blur:contrast": 0.95, "decoration:blur:brightness": 1.0,
                "decoration:blur:vibrancy": 0.6, "decoration:blur:xray": false,
                "decoration:rounding": 18, "decoration:rounding_power": 3.0,
                "general:gaps_in": 5, "general:gaps_out": 8, "general:border_size": 1,
                "decoration:active_opacity": 0.96, "decoration:inactive_opacity": 0.88,
                "decoration:shadow:enabled": true, "decoration:shadow:range": 24, "decoration:shadow:render_power": 3,
                "animations:enabled": true
            }
        },
        {
            name: "Tiết kiệm pin / Siêu mượt",
            icon: "battery_saver",
            desc: "Tắt blur & đổ bóng, giữ bo góc gọn gàng, tối ưu GPU cho laptop.",
            values: {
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
            values: {
                "decoration:blur:enabled": true, "decoration:blur:size": 6, "decoration:blur:passes": 2,
                "decoration:blur:xray": true,
                "decoration:rounding": 6, "decoration:rounding_power": 2.0,
                "general:gaps_in": 6, "general:gaps_out": 10, "general:border_size": 2,
                "decoration:active_opacity": 1.0, "decoration:inactive_opacity": 0.94,
                "decoration:shadow:enabled": true, "decoration:shadow:range": 14, "decoration:shadow:render_power": 4,
                "animations:enabled": true
            }
        },
        {
            name: "Mặc định illogical-impulse",
            icon: "restart_alt",
            desc: "Thông số gốc chuẩn của bộ dotfile illogical-impulse.",
            values: {
                "decoration:blur:enabled": true, "decoration:blur:size": 10, "decoration:blur:passes": 3,
                "decoration:blur:noise": 0.05, "decoration:blur:contrast": 0.89, "decoration:blur:brightness": 1.0,
                "decoration:blur:vibrancy": 0.5, "decoration:blur:xray": true, "decoration:blur:popups": false,
                "decoration:rounding": 18, "decoration:rounding_power": 2.5,
                "general:gaps_in": 4, "general:gaps_out": 5, "general:border_size": 1,
                "decoration:active_opacity": 1.0, "decoration:inactive_opacity": 1.0,
                "decoration:shadow:enabled": true, "decoration:shadow:range": 20, "decoration:shadow:render_power": 4,
                "decoration:dim_inactive": true, "decoration:dim_strength": 0.05, "decoration:dim_special": 0.2,
                "animations:enabled": true
            }
        }
    ]

    function colorOf(key, fallback) {
        return (palette && palette[key]) ? palette[key] : fallback;
    }

    function getVal(key, fallback) {
        return (values && values[key] !== undefined) ? values[key] : fallback;
    }

    function setLive(key, val) {
        let next = Object.assign({}, values);
        next[key] = val;
        values = next;
        dirty = true;
        statusText = "Đã áp dụng trực tiếp • Chưa lưu vĩnh viễn";
        Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py", "--set", key, String(val)]);
    }

    function applyPreset(presetObj) {
        let next = Object.assign({}, values);
        const pv = presetObj.values;
        for (const k in pv) {
            next[k] = pv[k];
            Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py", "--set", k, String(pv[k])]);
        }
        values = next;
        dirty = true;
        statusText = "Đã áp dụng preset \"" + presetObj.name + "\" • Bấm Lưu để giữ lại";
    }

    function saveAll() {
        saveProc.command = ["python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py", "--save", JSON.stringify(values)];
        saveProc.running = true;
    }

    function resetAll() {
        resetProc.running = true;
    }

    // Live Material You colors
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

    // Initial read of live Hyprland options
    Process {
        id: readProc
        command: ["python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py", "--read"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.values = JSON.parse(this.text);
                    root.loaded = true;
                } catch (e) {
                    console.warn("[HyprTweaks] Read error:", e);
                }
            }
        }
    }

    Process {
        id: saveProc
        running: false
        onExited: (code) => {
            if (code === 0) {
                root.dirty = false;
                root.statusText = "Đã lưu vĩnh viễn vào ~/.config/hypr/custom/general.lua ✓";
            } else {
                root.statusText = "Lỗi khi lưu cấu hình!";
            }
        }
    }

    Process {
        id: resetProc
        command: ["python3", Quickshell.env("HOME") + "/scripts/hypr_tweaks.py", "--reset"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.values = JSON.parse(this.text);
                    root.dirty = false;
                    root.statusText = "Đã khôi phục mặc định và reload Hyprland ✓";
                } catch (e) {}
            }
        }
    }

    PanelWindow {
        id: win
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "quickshell:hypr-tweaks"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        // Very light scrim so user can clearly see live blur/gaps/rounding changes behind the app
        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(root.colorOf("scrim", "#000000"), 0.16)
            MouseArea {
                anchors.fill: parent
                onClicked: Qt.quit()
            }
        }

        // Main Card
        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.min(parent.width - 100, 940)
            height: Math.min(parent.height - 90, 680)
            radius: 26
            color: Qt.alpha(root.colorOf("surface_container_low", "#1b1c1d"), 0.90)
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
                spacing: 16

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
                            text: "Hyprland Tweaks"
                            font.family: "Google Sans Flex"
                            font.pixelSize: 20
                            font.weight: Font.DemiBold
                            color: root.colorOf("on_surface", "#e4e2e3")
                        }
                        Text {
                            text: "Chỉnh sửa trực tiếp Blur, Bo góc, Viền, Bóng & Hiệu ứng • SUPER + , để mở nhanh"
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

                // Body: Left Sidebar + Right Content
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 18

                    // Left Navigation Rail
                    ColumnLayout {
                        Layout.preferredWidth: 205
                        Layout.fillHeight: true
                        spacing: 6

                        Repeater {
                            model: root.tabs

                            Rectangle {
                                required property var modelData
                                required property int index
                                property bool active: root.currentTab === index
                                Layout.fillWidth: true
                                Layout.preferredHeight: 44
                                radius: 14
                                color: active
                                    ? root.colorOf("primary_container", "#3d4852")
                                    : (navMouse.containsMouse ? root.colorOf("surface_container_high", "#292a2b") : "transparent")

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 12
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
                                    onClicked: root.currentTab = index
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }

                    // Right Scrollable Controls Area
                    Flickable {
                        id: contentScroll
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: controlsCol.implicitHeight + 12
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        ColumnLayout {
                            id: controlsCol
                            width: contentScroll.width - 8
                            spacing: 10

                            // Controls for tabs 0..3
                            Repeater {
                                model: root.currentTab < 4 ? root.tabControls[root.tabs[root.currentTab].id] : []

                                Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: itemRow.implicitHeight + 24
                                    radius: 16
                                    color: root.colorOf("surface_container", "#1f2021")
                                    border.width: 1
                                    border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.38)

                                    ColumnLayout {
                                        id: itemRow
                                        anchors {
                                            left: parent.left
                                            right: parent.right
                                            top: parent.top
                                            margins: 14
                                        }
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

                                            // Value badge for sliders
                                            Rectangle {
                                                visible: modelData.type === "slider"
                                                implicitWidth: valText.implicitWidth + 16
                                                implicitHeight: 26
                                                radius: 10
                                                color: root.colorOf("secondary_container", "#41474d")

                                                Text {
                                                    id: valText
                                                    anchors.centerIn: parent
                                                    text: {
                                                        const v = Number(root.getVal(modelData.key, modelData.min));
                                                        return modelData.decimals === 0 ? String(Math.round(v)) : v.toFixed(modelData.decimals);
                                                    }
                                                    font.family: "JetBrains Mono NF"
                                                    font.pixelSize: 12
                                                    font.weight: Font.Medium
                                                    color: root.colorOf("on_secondary_container", "#dde3ea")
                                                }
                                            }

                                            // Material 3 Toggle Switch
                                            Rectangle {
                                                visible: modelData.type === "toggle"
                                                property bool checked: Boolean(root.getVal(modelData.key, false))
                                                implicitWidth: 50
                                                implicitHeight: 28
                                                radius: 14
                                                color: checked
                                                    ? root.colorOf("primary", "#bdc8d3")
                                                    : root.colorOf("surface_container_highest", "#343536")
                                                border.width: checked ? 0 : 1
                                                border.color: root.colorOf("outline_variant", "#464748")

                                                Behavior on color { ColorAnimation { duration: 140 } }

                                                Rectangle {
                                                    width: parent.checked ? 22 : 16
                                                    height: width
                                                    radius: width / 2
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    x: parent.checked ? (parent.width - width - 3) : 6
                                                    color: parent.checked
                                                        ? root.colorOf("on_primary", "#27323b")
                                                        : root.colorOf("on_surface_variant", "#c7c6c7")

                                                    Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                                    Behavior on width { NumberAnimation { duration: 140 } }
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.setLive(modelData.key, !parent.checked)
                                                }
                                            }
                                        }

                                        // Material 3 Slider
                                        Slider {
                                            visible: modelData.type === "slider"
                                            Layout.fillWidth: true
                                            from: modelData.min !== undefined ? modelData.min : 0
                                            to: modelData.max !== undefined ? modelData.max : 10
                                            stepSize: modelData.step !== undefined ? modelData.step : 1
                                            value: Number(root.getVal(modelData.key, from))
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

                            // Presets Tab (index 4)
                            Repeater {
                                model: root.currentTab === 4 ? root.presets : []

                                Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: presetRow.implicitHeight + 28
                                    radius: 16
                                    color: presetHover.containsMouse
                                        ? root.colorOf("surface_container_high", "#292a2b")
                                        : root.colorOf("surface_container", "#1f2021")
                                    border.width: 1
                                    border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.45)

                                    RowLayout {
                                        id: presetRow
                                        anchors {
                                            left: parent.left
                                            right: parent.right
                                            verticalCenter: parent.verticalCenter
                                            leftMargin: 16
                                            rightMargin: 16
                                        }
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
                                                font.pixelSize: 15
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

                    // Reset button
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

                    // Save button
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
                                text: "Lưu vĩnh viễn"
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
