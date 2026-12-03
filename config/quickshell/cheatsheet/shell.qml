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
        primary_container: "#3d4852",
        on_primary_container: "#d9e4f0",
        secondary_container: "#41474d",
        on_secondary_container: "#dde3ea",
        outline_variant: "#464748",
        scrim: "#000000"
    })

    property var allCategories: []
    property string searchQuery: ""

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

    function colorOf(key, fallback) {
        return (palette && palette[key]) ? palette[key] : fallback;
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
            width: Math.min(parent.width - 80, 1220)
            height: Math.min(parent.height - 80, 760)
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

            // Swallow clicks inside the card so they don't hit the scrim
            MouseArea {
                anchors.fill: parent
            }

            Keys.onEscapePressed: Qt.quit()

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 18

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
                            text: "keyboard"
                            font.family: "Material Symbols Rounded"
                            font.pixelSize: 22
                            color: root.colorOf("on_primary_container", "#d9e4f0")
                        }
                    }

                    ColumnLayout {
                        spacing: 1
                        Text {
                            text: "Keybinds Cheatsheet"
                            font.family: "Google Sans Flex"
                            font.pixelSize: 21
                            font.weight: Font.DemiBold
                            color: root.colorOf("on_surface", "#e4e2e3")
                        }
                        Text {
                            text: "Hyprland • illogical-impulse • Nhấn Esc hoặc SUPER + / để đóng"
                            font.family: "Google Sans Flex"
                            font.pixelSize: 12
                            color: root.colorOf("on_surface_variant", "#c7c6c7")
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Pill search box
                    Rectangle {
                        Layout.preferredWidth: 300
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

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Tìm phím tắt..."
                                    font: searchInput.font
                                    color: Qt.alpha(root.colorOf("on_surface_variant", "#c7c6c7"), 0.65)
                                    visible: searchInput.text.length === 0
                                }
                            }

                            // Clear button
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

                // Scrollable 3-column grid of category cards
                Flickable {
                    id: scrollArea
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: width
                    contentHeight: gridLayout.implicitHeight + 12
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                    }

                    GridLayout {
                        id: gridLayout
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

                                    // Category title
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

                                    // Keybind rows
                                    Repeater {
                                        model: modelData.items

                                        RowLayout {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            spacing: 8

                                            // Keycaps flow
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
                                                            font.family: isSuper ? "JetBrains Mono NF" : "JetBrains Mono NF"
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

                    // Empty state when search has no matches
                    Text {
                        visible: root.filteredCategories.length === 0 && root.searchQuery.length > 0
                        anchors.centerIn: parent
                        text: "Không tìm thấy phím tắt nào cho \"" + root.searchQuery + "\""
                        font.family: "Google Sans Flex"
                        font.pixelSize: 15
                        color: root.colorOf("on_surface_variant", "#c7c6c7")
                    }
                }
            }
        }
    }
}
