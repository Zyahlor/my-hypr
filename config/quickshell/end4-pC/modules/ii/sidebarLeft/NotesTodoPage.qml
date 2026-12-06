pragma ComponentBehavior: Bound

import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property string selectedNoteId: ""
    property bool _suppressSave: false

    readonly property var currentNote: {
        const list = Notes.list ?? [];
        if (list.length === 0) return null;
        return list.find(n => n.id === root.selectedNoteId) ?? list[0];
    }

    readonly property int pendingCount: (Todo.list ?? []).filter(t => !t.done).length
    readonly property int doneCount: (Todo.list ?? []).filter(t => t.done).length

    function selectOrCreateNote() {
        const list = Notes.list ?? [];
        if (list.length === 0) {
            const id = Notes.addNote("", []);
            root.selectedNoteId = id;
        } else if (!list.some(n => n.id === root.selectedNoteId)) {
            root.selectedNoteId = list[0].id;
        }
        root.syncEditorFromNote();
    }

    function syncEditorFromNote() {
        root._suppressSave = true;
        noteEditor.text = root.currentNote?.content ?? "";
        root._suppressSave = false;
    }

    onCurrentNoteChanged: {
        if (root.currentNote && root.currentNote.id !== root.selectedNoteId) {
            root.selectedNoteId = root.currentNote.id;
        }
        if (!noteEditor.activeFocus) {
            root.syncEditorFromNote();
        }
    }

    Component.onCompleted: {
        Qt.callLater(() => root.selectOrCreateNote());
    }

    Timer {
        id: saveDebounce
        interval: 300
        onTriggered: {
            if (root.currentNote) {
                Notes.updateNote(root.currentNote.id, noteEditor.text);
            } else if (noteEditor.text.length > 0) {
                root.selectedNoteId = Notes.addNote(noteEditor.text, []);
            }
        }
    }

    ColumnLayout {
        anchors {
            fill: parent
            margins: 10
        }
        spacing: 10

        // ── Quick Notes Card ──────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 240
            Layout.minimumHeight: 190
            radius: Appearance.rounding.normal
            color: Appearance.colors.colLayer2
            border.width: 1
            border.color: Appearance.colors.colLayer0Border

            ColumnLayout {
                anchors {
                    fill: parent
                    margins: 12
                }
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    MaterialSymbol {
                        text: "sticky_note_2"
                        fill: 1
                        iconSize: Appearance.font.pixelSize.large
                        color: Appearance.colors.colPrimary
                    }

                    StyledText {
                        text: Translation.tr("Quick Notes")
                        font.pixelSize: Appearance.font.pixelSize.normal
                        font.weight: Font.DemiBold
                        color: Appearance.colors.colOnLayer1
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: saveDebounce.running ? Translation.tr("Saving...") : Translation.tr("Saved")
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        color: Appearance.colors.colSubtext
                    }

                    RippleButton {
                        implicitWidth: 30
                        implicitHeight: 30
                        buttonRadius: Appearance.rounding.full
                        colBackground: Appearance.colors.colPrimaryContainer
                        colBackgroundHover: Appearance.colors.colPrimary
                        onClicked: {
                            saveDebounce.stop();
                            const id = Notes.addNote("", []);
                            root.selectedNoteId = id;
                            root.syncEditorFromNote();
                            noteEditor.forceActiveFocus();
                        }
                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "add"
                            iconSize: 18
                            color: Appearance.colors.colOnPrimaryContainer
                        }
                        StyledToolTip { text: Translation.tr("New note") }
                    }

                    RippleButton {
                        visible: (Notes.list ?? []).length > 0
                        implicitWidth: 30
                        implicitHeight: 30
                        buttonRadius: Appearance.rounding.full
                        colBackground: "transparent"
                        colBackgroundHover: Appearance.colors.colLayer3
                        onClicked: {
                            if (!root.currentNote) return;
                            saveDebounce.stop();
                            Notes.deleteNote(root.currentNote.id);
                            Qt.callLater(() => root.selectOrCreateNote());
                        }
                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "delete_outline"
                            iconSize: 18
                            color: Appearance.colors.colSubtext
                        }
                        StyledToolTip { text: Translation.tr("Delete note") }
                    }
                }

                // Note switcher pills (when 2+ notes)
                Flickable {
                    visible: (Notes.list ?? []).length > 1
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    contentWidth: notesPillRow.implicitWidth
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Row {
                        id: notesPillRow
                        spacing: 6

                        Repeater {
                            model: Notes.list ?? []
                            delegate: RippleButton {
                                required property var modelData
                                required property int index
                                readonly property bool selected: root.currentNote?.id === modelData.id
                                implicitWidth: Math.min(130, pillText.implicitWidth + 18)
                                implicitHeight: 26
                                buttonRadius: Appearance.rounding.full
                                colBackground: selected ? Appearance.colors.colPrimary : Appearance.colors.colLayer1
                                colBackgroundHover: selected ? Appearance.colors.colPrimary : Appearance.colors.colLayer3
                                onClicked: {
                                    saveDebounce.stop();
                                    if (root.currentNote) Notes.updateNote(root.currentNote.id, noteEditor.text);
                                    root.selectedNoteId = modelData.id;
                                    root.syncEditorFromNote();
                                }
                                contentItem: StyledText {
                                    id: pillText
                                    anchors.centerIn: parent
                                    width: Math.min(112, implicitWidth)
                                    elide: Text.ElideRight
                                    text: {
                                        const line = String(modelData.content ?? "").trim().split("\n")[0];
                                        return line.length > 0 ? line : Translation.tr("Note %1").arg(index + 1);
                                    }
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: selected ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Appearance.rounding.small
                    color: Appearance.colors.colLayer1
                    border.width: noteEditor.activeFocus ? 1 : 0
                    border.color: Appearance.colors.colPrimary

                    ScrollView {
                        anchors.fill: parent
                        anchors.margins: 8
                        clip: true

                        StyledTextArea {
                            id: noteEditor
                            width: parent.width
                            wrapMode: TextEdit.Wrap
                            placeholderText: Translation.tr("Type a quick note (auto-saved)...")
                            background: null
                            onTextChanged: {
                                if (!root._suppressSave) saveDebounce.restart();
                            }
                        }
                    }
                }
            }
        }

        // ── To-Do Checklist Card ──────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 300
            Layout.minimumHeight: 220
            radius: Appearance.rounding.normal
            color: Appearance.colors.colLayer2
            border.width: 1
            border.color: Appearance.colors.colLayer0Border

            ColumnLayout {
                anchors {
                    fill: parent
                    margins: 12
                }
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    MaterialSymbol {
                        text: "checklist"
                        fill: 1
                        iconSize: Appearance.font.pixelSize.large
                        color: Appearance.colors.colSecondary
                    }

                    StyledText {
                        text: Translation.tr("To-Do")
                        font.pixelSize: Appearance.font.pixelSize.normal
                        font.weight: Font.DemiBold
                        color: Appearance.colors.colOnLayer1
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.pendingCount > 0
                            ? Translation.tr("%1 pending").arg(root.pendingCount)
                            : Translation.tr("All clear")
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        color: Appearance.colors.colSubtext
                    }

                    RippleButton {
                        visible: root.doneCount > 0
                        implicitWidth: clearDoneText.implicitWidth + 14
                        implicitHeight: 26
                        buttonRadius: Appearance.rounding.full
                        colBackground: Appearance.colors.colLayer1
                        colBackgroundHover: Appearance.colors.colLayer3
                        onClicked: {
                            const items = (Todo.list ?? []).slice();
                            for (let i = items.length - 1; i >= 0; i--) {
                                if (items[i].done) Todo.deleteItem(i);
                            }
                        }
                        contentItem: StyledText {
                            id: clearDoneText
                            anchors.centerIn: parent
                            text: Translation.tr("Clear done")
                            font.pixelSize: Appearance.font.pixelSize.smallest
                            color: Appearance.colors.colSubtext
                        }
                    }
                }

                // Add task input
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 38
                    radius: Appearance.rounding.small
                    color: Appearance.colors.colLayer1
                    border.width: taskInput.activeFocus ? 1 : 0
                    border.color: Appearance.colors.colPrimary

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 10
                            rightMargin: 4
                        }
                        spacing: 6

                        StyledTextInput {
                            id: taskInput
                            Layout.fillWidth: true
                            verticalAlignment: Text.AlignVCenter
                            clip: true
                            Keys.onReturnPressed: addTaskBtn.clicked()
                            Keys.onEnterPressed: addTaskBtn.clicked()

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: taskInput.text.length === 0
                                text: Translation.tr("Add a task...")
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.m3colors.m3outline
                            }
                        }

                        RippleButton {
                            id: addTaskBtn
                            implicitWidth: 30
                            implicitHeight: 30
                            buttonRadius: Appearance.rounding.small
                            colBackground: Appearance.colors.colPrimaryContainer
                            colBackgroundHover: Appearance.colors.colPrimary
                            onClicked: {
                                const txt = taskInput.text.trim();
                                if (txt.length === 0) return;
                                Todo.addTask(txt);
                                taskInput.text = "";
                            }
                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                text: "add"
                                iconSize: 18
                                color: Appearance.colors.colOnPrimaryContainer
                            }
                        }
                    }
                }

                // Task list
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: Todo.list ?? []

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        implicitHeight: Math.max(36, taskLabel.implicitHeight + 14)
                        radius: Appearance.rounding.small
                        color: modelData.done
                            ? ColorUtils.applyAlpha(Appearance.colors.colLayer1, 0.55)
                            : Appearance.colors.colLayer1

                        RowLayout {
                            anchors {
                                fill: parent
                                leftMargin: 6
                                rightMargin: 6
                            }
                            spacing: 6

                            RippleButton {
                                implicitWidth: 28
                                implicitHeight: 28
                                buttonRadius: Appearance.rounding.full
                                colBackground: "transparent"
                                onClicked: {
                                    if (modelData.done) Todo.markUnfinished(index);
                                    else Todo.markDone(index);
                                }
                                contentItem: MaterialSymbol {
                                    anchors.centerIn: parent
                                    text: modelData.done ? "check_circle" : "radio_button_unchecked"
                                    fill: modelData.done ? 1 : 0
                                    iconSize: 20
                                    color: modelData.done ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                                }
                            }

                            StyledText {
                                id: taskLabel
                                Layout.fillWidth: true
                                text: String(modelData.content ?? "")
                                wrapMode: Text.Wrap
                                font.pixelSize: Appearance.font.pixelSize.small
                                font.strikeout: Boolean(modelData.done)
                                color: modelData.done ? Appearance.colors.colSubtext : Appearance.colors.colOnLayer1
                            }

                            RippleButton {
                                implicitWidth: 26
                                implicitHeight: 26
                                buttonRadius: Appearance.rounding.full
                                colBackground: "transparent"
                                colBackgroundHover: Appearance.colors.colLayer3
                                onClicked: Todo.deleteItem(index)
                                contentItem: MaterialSymbol {
                                    anchors.centerIn: parent
                                    text: "close"
                                    iconSize: 16
                                    color: Appearance.colors.colSubtext
                                }
                            }
                        }
                    }

                    StyledText {
                        anchors.centerIn: parent
                        visible: (Todo.list ?? []).length === 0
                        text: Translation.tr("No tasks yet")
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colSubtext
                    }
                }
            }
        }
    }
}
