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
        scrim: "#000000"
    })

    property int activeTab: 0 // 0 = Keybinds, 1 = Pacman & Yay
    property var allCategories: []
    property string searchQuery: ""
    property string copiedText: ""

    readonly property var pacmanCategories: [
        {
            category: "Cập nhật & Cài gói (Pacman)",
            icon: "download",
            items: [
                { cmd: "sudo pacman -Syu",           desc: "Cập nhật toàn bộ hệ thống" },
                { cmd: "sudo pacman -S <tên_gói>",   desc: "Cài gói mới từ kho chính thức" },
                { cmd: "sudo pacman -S --needed <gói>", desc: "Chỉ cài nếu chưa có (bỏ qua gói đã cài)" },
                { cmd: "sudo pacman -U <file.pkg.tar.zst>", desc: "Cài gói từ file cục bộ" },
                { cmd: "sudo pacman -Syuw",          desc: "Tải trước bản cập nhật (chưa cài ngay)" }
            ]
        },
        {
            category: "Tìm kiếm & Kiểm tra (Pacman)",
            icon: "search",
            items: [
                { cmd: "pacman -Ss <từ_khóa>",       desc: "Tìm gói trên kho Arch" },
                { cmd: "pacman -Qs <từ_khóa>",       desc: "Tìm gói đã cài trên máy" },
                { cmd: "pacman -Si <tên_gói>",       desc: "Xem thông tin chi tiết gói trên kho" },
                { cmd: "pacman -Qi <tên_gói>",       desc: "Xem thông tin gói đã cài" },
                { cmd: "pacman -Ql <tên_gói>",       desc: "Liệt kê tất cả file do gói cài ra" },
                { cmd: "pacman -Qo <đường_dẫn>",     desc: "Xem file này thuộc về gói nào" },
                { cmd: "pacman -Qe",                 desc: "Liệt kê các gói tự cài (explicit)" },
                { cmd: "pacman -Qm",                 desc: "Liệt kê các gói AUR / ngoài kho" }
            ]
        },
        {
            category: "Gỡ bỏ & Dọn dẹp (Pacman)",
            icon: "delete_sweep",
            items: [
                { cmd: "sudo pacman -Rns <tên_gói>", desc: "Gỡ gói + file cấu hình + gói phụ thừa" },
                { cmd: "sudo pacman -R <tên_gói>",   desc: "Chỉ gỡ gói (giữ lại gói phụ)" },
                { cmd: "pacman -Qdtq",               desc: "Liệt kê gói mồ côi (không ai dùng nữa)" },
                { cmd: "sudo pacman -Rns $(pacman -Qdtq)", desc: "Xóa sạch toàn bộ gói mồ côi" },
                { cmd: "sudo pacman -Sc",            desc: "Xóa cache gói cũ (giữ bản đang dùng)" },
                { cmd: "sudo pacman -Scc",           desc: "Xóa toàn bộ cache tải về (/var/cache)" }
            ]
        },
        {
            category: "Yay & AUR (Gói cộng đồng)",
            icon: "extension",
            items: [
                { cmd: "yay",                        desc: "Cập nhật cả hệ thống + toàn bộ gói AUR" },
                { cmd: "yay -Sua",                   desc: "Chỉ cập nhật các gói AUR" },
                { cmd: "yay -S <tên_gói>",           desc: "Tìm & cài gói từ kho chính thức hoặc AUR" },
                { cmd: "yay -Ss <từ_khóa>",          desc: "Tìm gói trên cả Arch lẫn AUR" },
                { cmd: "yay -Rns <tên_gói>",         desc: "Gỡ gói (cả AUR lẫn repo)" },
                { cmd: "yay -Yc",                    desc: "Xóa các gói build/phụ thừa của AUR" },
                { cmd: "yay -Sc",                    desc: "Dọn cache build của yay" },
                { cmd: "yay -Ps",                    desc: "Xem thống kê gói & dung lượng đã cài" }
            ]
        },
        {
            category: "Sửa lỗi thường gặp",
            icon: "build_circle",
            items: [
                { cmd: "sudo rm /var/lib/pacman/db.lck", desc: "Mở khóa khi pacman báo unable to lock database" },
                { cmd: "sudo pacman -Sy archlinux-keyring", desc: "Sửa lỗi chữ ký PGP / keyring hết hạn" },
                { cmd: "sudo pacman -Syu --overwrite '*'", desc: "Ghi đè khi báo lỗi file exists in filesystem" },
                { cmd: "sudo reflector --latest 10 --sort rate --save /etc/pacman.d/mirrorlist", desc: "Cập nhật danh sách mirror tải nhanh nhất" }
            ]
        },
        {
            category: "Systemd & Dịch vụ hay dùng",
            icon: "settings_applications",
            items: [
                { cmd: "sudo systemctl enable --now <service>", desc: "Bật dịch vụ chạy ngay & tự khởi động" },
                { cmd: "sudo systemctl restart <service>", desc: "Khởi động lại một dịch vụ hệ thống" },
                { cmd: "systemctl status <service>", desc: "Xem trạng thái & log của dịch vụ" },
                { cmd: "journalctl -xe -p err",      desc: "Xem các lỗi hệ thống gần nhất" }
            ]
        }
    ]

    property var filteredCategories: {
        const q = searchQuery.trim().toLowerCase();
        if (!q) return allCategories;
        let out = [];
        for (let i = 0; i < allCategories.length; i++) {
            const c = allCategories[i];
            const catMatch = c.category.toLowerCase().includes(q);
            let matched = [];
            for (let j = 0; j < c.items.length; j++) {
                const it = c.items[j];
                const keyStr = it.keys.join(" ").toLowerCase();
                if (catMatch || it.desc.toLowerCase().includes(q) || keyStr.includes(q)) {
                    matched.push(it);
                }
            }
            if (matched.length > 0) {
                out.push({ category: c.category, icon: c.icon, items: matched });
            }
        }
        return out;
    }

    property var filteredPacman: {
        const q = searchQuery.trim().toLowerCase();
        if (!q) return pacmanCategories;
        let out = [];
        for (let i = 0; i < pacmanCategories.length; i++) {
            const c = pacmanCategories[i];
            const catMatch = c.category.toLowerCase().includes(q);
            let matched = [];
            for (let j = 0; j < c.items.length; j++) {
                const it = c.items[j];
                if (catMatch || it.cmd.toLowerCase().includes(q) || it.desc.toLowerCase().includes(q)) {
                    matched.push(it);
                }
            }
            if (matched.length > 0) {
                out.push({ category: c.category, icon: c.icon, items: matched });
            }
        }
        return out;
    }

    function colorOf(key, fallback) {
        return (palette && palette[key]) ? palette[key] : fallback;
    }

    function copyCommand(cmd) {
        Quickshell.execDetached(["wl-copy", cmd]);
        copiedText = "Đã copy: " + cmd;
        copyResetTimer.restart();
    }

    Timer {
        id: copyResetTimer
        interval: 2200
        onTriggered: root.copiedText = ""
    }

    // Load Material You colors from illogical-impulse state
    FileView {
        id: colorsFile
        path: Quickshell.env("HOME") + "/.local/state/quickshell/user/generated/colors.json"
        blockLoading: true
        onLoaded: {
            try {
                const parsed = JSON.parse(colorsFile.text());
                if (parsed) root.palette = parsed;
            } catch (e) {
                console.warn("[Cheatsheet] Failed to parse colors.json:", e);
            }
        }
    }

    // Load live Hyprland keybinds
    Process {
        id: bindsProc
        command: ["python3", Quickshell.env("HOME") + "/scripts/keybinds_cheatsheet.py", "--json"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(this.text);
                    if (Array.isArray(parsed)) root.allCategories = parsed;
                } catch (e) {
                    console.warn("[Cheatsheet] Failed to parse binds JSON:", e);
                }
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
        WlrLayershell.namespace: "quickshell:cheatsheet"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        // Dimmed backdrop — click anywhere outside card to dismiss
        Rectangle {
            id: scrim
            anchors.fill: parent
            color: Qt.alpha(root.colorOf("scrim", "#000000"), 0.42)
            opacity: 0

            Component.onCompleted: opacity = 1
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                onClicked: Qt.quit()
            }
        }

        // Main Material You Card
        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 1240)
            height: Math.min(parent.height - 80, 770)
            radius: 26
            color: Qt.alpha(root.colorOf("surface_container_low", "#1b1c1d"), 0.94)
            border.width: 1
            border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.7)
            clip: true

            scale: 0.96
            opacity: 0
            Component.onCompleted: {
                scale = 1.0;
                opacity = 1.0;
                searchInput.forceActiveFocus();
            }
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            // Swallow clicks inside the card
            MouseArea {
                anchors.fill: parent
            }

            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_Escape) {
                    Qt.quit();
                } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_Tab) {
                    root.activeTab = (root.activeTab + 1) % 2;
                    scrollArea.contentY = 0;
                    event.accepted = true;
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 16

                // Header bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    // Icon pill
                    Rectangle {
                        implicitWidth: 42
                        implicitHeight: 42
                        radius: 21
                        color: root.colorOf("primary_container", "#3d4852")

                        Text {
                            anchors.centerIn: parent
                            text: root.activeTab === 0 ? "keyboard" : "terminal"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 22
                            color: root.colorOf("on_primary_container", "#d9e4f0")
                        }
                    }

                    ColumnLayout {
                        spacing: 1
                        Text {
                            text: "Cheatsheet"
                            font.family: "Google Sans Flex"
                            font.pixelSize: 21
                            font.weight: Font.DemiBold
                            color: root.colorOf("on_surface", "#e4e2e3")
                        }
                        Text {
                            text: root.copiedText !== ""
                                ? root.copiedText
                                : (root.activeTab === 0
                                    ? "Ctrl+Tab đổi tab • Esc hoặc SUPER + / để đóng"
                                    : "Click vào lệnh để copy • Ctrl+Tab đổi tab • Esc để đóng")
                            font.family: "Google Sans Flex"
                            font.pixelSize: 12
                            color: root.copiedText !== ""
                                ? root.colorOf("primary", "#bdc8d3")
                                : root.colorOf("on_surface_variant", "#c7c6c7")
                        }
                    }

                    // Segmented Tab Switcher
                    Rectangle {
                        Layout.leftMargin: 12
                        implicitWidth: tabRow.implicitWidth + 8
                        implicitHeight: 40
                        radius: 20
                        color: root.colorOf("surface_container_high", "#292a2b")
                        border.width: 1
                        border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.5)

                        RowLayout {
                            id: tabRow
                            anchors.centerIn: parent
                            spacing: 4

                            Repeater {
                                model: [
                                    { label: "Phím tắt", icon: "keyboard" },
                                    { label: "Pacman & Yay", icon: "terminal" }
                                ]

                                Rectangle {
                                    required property var modelData
                                    required property int index
                                    property bool active: root.activeTab === index
                                    implicitWidth: tInner.implicitWidth + 22
                                    implicitHeight: 32
                                    radius: 16
                                    color: active
                                        ? root.colorOf("primary_container", "#3d4852")
                                        : (tabHover.containsMouse ? root.colorOf("surface_container_highest", "#343536") : "transparent")

                                    RowLayout {
                                        id: tInner
                                        anchors.centerIn: parent
                                        spacing: 6
                                        Text {
                                            text: modelData.icon
                                            font.family: "Material Symbols Rounded"
                                            font.pixelSize: 16
                                            color: active
                                                ? root.colorOf("on_primary_container", "#d9e4f0")
                                                : root.colorOf("on_surface_variant", "#c7c6c7")
                                        }
                                        Text {
                                            text: modelData.label
                                            font.family: "Google Sans Flex"
                                            font.pixelSize: 13
                                            font.weight: active ? Font.DemiBold : Font.Normal
                                            color: active
                                                ? root.colorOf("on_primary_container", "#d9e4f0")
                                                : root.colorOf("on_surface_variant", "#c7c6c7")
                                        }
                                    }

                                    MouseArea {
                                        id: tabHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.activeTab = index;
                                            scrollArea.contentY = 0;
                                            searchInput.forceActiveFocus();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Pill search box
                    Rectangle {
                        Layout.preferredWidth: 280
                        Layout.preferredHeight: 40
                        radius: 20
                        color: root.colorOf("surface_container_high", "#292a2b")
                        border.width: searchInput.activeFocus ? 2 : 1
                        border.color: searchInput.activeFocus
                            ? root.colorOf("primary", "#bdc8d3")
                            : Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.5)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 10
                            spacing: 8

                            Text {
                                text: "search"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 18
                                color: root.colorOf("on_surface_variant", "#c7c6c7")
                            }

                            TextInput {
                                id: searchInput
                                Layout.fillWidth: true
                                font.family: "Google Sans Flex"
                                font.pixelSize: 13
                                color: root.colorOf("on_surface", "#e4e2e3")
                                selectionColor: root.colorOf("primary_container", "#3d4852")
                                selectedTextColor: root.colorOf("on_primary_container", "#d9e4f0")
                                clip: true
                                onTextChanged: root.searchQuery = text
                                Keys.onEscapePressed: {
                                    if (text.length > 0) {
                                        text = "";
                                    } else {
                                        Qt.quit();
                                    }
                                }
                                Keys.onPressed: (event) => {
                                    if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_Tab) {
                                        root.activeTab = (root.activeTab + 1) % 2;
                                        scrollArea.contentY = 0;
                                        event.accepted = true;
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.activeTab === 0 ? "Tìm phím tắt..." : "Tìm lệnh pacman / yay..."
                                    font: searchInput.font
                                    color: Qt.alpha(root.colorOf("on_surface_variant", "#c7c6c7"), 0.65)
                                    visible: searchInput.text.length === 0
                                }
                            }

                            Rectangle {
                                visible: searchInput.text.length > 0
                                implicitWidth: 22
                                implicitHeight: 22
                                radius: 11
                                color: clearHover.containsMouse
                                    ? root.colorOf("surface_container_highest", "#343536")
                                    : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: "close"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 15
                                    color: root.colorOf("on_surface_variant", "#c7c6c7")
                                }
                                MouseArea {
                                    id: clearHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: searchInput.text = ""
                                }
                            }
                        }
                    }

                    // Close button
                    Rectangle {
                        implicitWidth: 40
                        implicitHeight: 40
                        radius: 20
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

                // Divider
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.45)
                }

                // Scrollable Content
                Flickable {
                    id: scrollArea
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: width
                    contentHeight: (root.activeTab === 0 ? gridLayout.implicitHeight : pacGrid.implicitHeight) + 12
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                    }

                    // ===== TAB 0: HYPRLAND KEYBINDS =====
                    GridLayout {
                        id: gridLayout
                        visible: root.activeTab === 0
                        width: scrollArea.width
                        columns: 3
                        columnSpacing: 14
                        rowSpacing: 14

                        Repeater {
                            model: root.filteredCategories

                            Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignTop
                                implicitHeight: catCol.implicitHeight + 28
                                radius: 18
                                color: root.colorOf("surface_container", "#1f2021")
                                border.width: 1
                                border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.4)

                                ColumnLayout {
                                    id: catCol
                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        top: parent.top
                                        margins: 14
                                    }
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Text {
                                            text: modelData.icon
                                            font.family: "Material Symbols Rounded"
                                            font.pixelSize: 18
                                            color: root.colorOf("primary", "#bdc8d3")
                                        }
                                        Text {
                                            text: modelData.category
                                            font.family: "Google Sans Flex"
                                            font.pixelSize: 14
                                            font.weight: Font.DemiBold
                                            color: root.colorOf("primary", "#bdc8d3")
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 1
                                        color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.35)
                                    }

                                    Repeater {
                                        model: modelData.items

                                        RowLayout {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            spacing: 8

                                            Row {
                                                spacing: 4
                                                Layout.alignment: Qt.AlignVCenter

                                                Repeater {
                                                    model: modelData.keys

                                                    Rectangle {
                                                        required property string modelData
                                                        property bool isSuper: modelData === "SUPER" || modelData === "Super"
                                                        height: 24
                                                        width: Math.max(keyLabel.implicitWidth + 12, 24)
                                                        radius: 7
                                                        color: isSuper
                                                            ? root.colorOf("primary_container", "#3d4852")
                                                            : root.colorOf("surface_container_highest", "#343536")
                                                        border.width: 1
                                                        border.color: isSuper
                                                            ? Qt.alpha(root.colorOf("primary", "#bdc8d3"), 0.35)
                                                            : Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.55)

                                                        Text {
                                                            id: keyLabel
                                                            anchors.centerIn: parent
                                                            text: isSuper ? "󰌽" : modelData
                                                            font.family: "JetBrains Mono NF"
                                                            font.pixelSize: isSuper ? 13 : 11
                                                            font.weight: Font.Medium
                                                            color: isSuper
                                                                ? root.colorOf("on_primary_container", "#d9e4f0")
                                                                : root.colorOf("on_surface", "#e4e2e3")
                                                        }
                                                    }
                                                }
                                            }

                                            Text {
                                                text: modelData.desc
                                                font.family: "Google Sans Flex"
                                                font.pixelSize: 13
                                                color: root.colorOf("on_surface_variant", "#c7c6c7")
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                                Layout.alignment: Qt.AlignVCenter
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ===== TAB 1: PACMAN & YAY AUR CHEATSHEET =====
                    GridLayout {
                        id: pacGrid
                        visible: root.activeTab === 1
                        width: scrollArea.width
                        columns: 2
                        columnSpacing: 14
                        rowSpacing: 14

                        Repeater {
                            model: root.filteredPacman

                            Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignTop
                                implicitHeight: pacCol.implicitHeight + 28
                                radius: 18
                                color: root.colorOf("surface_container", "#1f2021")
                                border.width: 1
                                border.color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.4)

                                ColumnLayout {
                                    id: pacCol
                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        top: parent.top
                                        margins: 14
                                    }
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Text {
                                            text: modelData.icon
                                            font.family: "Material Symbols Rounded"
                                            font.pixelSize: 18
                                            color: root.colorOf("primary", "#bdc8d3")
                                        }
                                        Text {
                                            text: modelData.category
                                            font.family: "Google Sans Flex"
                                            font.pixelSize: 14
                                            font.weight: Font.DemiBold
                                            color: root.colorOf("primary", "#bdc8d3")
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 1
                                        color: Qt.alpha(root.colorOf("outline_variant", "#464748"), 0.35)
                                    }

                                    Repeater {
                                        model: modelData.items

                                        Rectangle {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: pacItemCol.implicitHeight + 12
                                            radius: 10
                                            color: cmdHover.containsMouse
                                                ? root.colorOf("surface_container_high", "#292a2b")
                                                : "transparent"

                                            ColumnLayout {
                                                id: pacItemCol
                                                anchors {
                                                    left: parent.left
                                                    right: parent.right
                                                    verticalCenter: parent.verticalCenter
                                                    leftMargin: 8
                                                    rightMargin: 8
                                                }
                                                spacing: 3

                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 8

                                                    Rectangle {
                                                        height: 24
                                                        Layout.maximumWidth: parent.width - 28
                                                        width: Math.min(cmdTxt.implicitWidth + 16, parent.width - 28)
                                                        radius: 7
                                                        color: root.colorOf("primary_container", "#3d4852")

                                                        Text {
                                                            id: cmdTxt
                                                            anchors {
                                                                left: parent.left
                                                                right: parent.right
                                                                verticalCenter: parent.verticalCenter
                                                                leftMargin: 8
                                                                rightMargin: 8
                                                            }
                                                            text: modelData.cmd
                                                            font.family: "JetBrains Mono NF"
                                                            font.pixelSize: 11
                                                            font.weight: Font.Medium
                                                            color: root.colorOf("on_primary_container", "#d9e4f0")
                                                            elide: Text.ElideRight
                                                        }
                                                    }

                                                    Item { Layout.fillWidth: true }

                                                    Text {
                                                        visible: cmdHover.containsMouse
                                                        text: "content_copy"
                                                        font.family: "Material Symbols Rounded"
                                                        font.pixelSize: 15
                                                        color: root.colorOf("primary", "#bdc8d3")
                                                    }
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

                                            MouseArea {
                                                id: cmdHover
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.copyCommand(modelData.cmd)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Empty state
                    Text {
                        visible: ((root.activeTab === 0 && root.filteredCategories.length === 0) ||
                                  (root.activeTab === 1 && root.filteredPacman.length === 0)) && root.searchQuery.length > 0
                        anchors.centerIn: parent
                        text: "Không tìm thấy kết quả nào cho \"" + root.searchQuery + "\""
                        font.family: "Google Sans Flex"
                        font.pixelSize: 15
                        color: root.colorOf("on_surface_variant", "#c7c6c7")
                    }
                }
            }
        }
    }
}
