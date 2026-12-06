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

    property string mode: "pomodoro" // "pomodoro" | "countdown" | "stopwatch"

    function formatStopwatch(ticks10ms) {
        const total = Math.max(0, Math.floor(ticks10ms));
        const cs = total % 100;
        const sec = Math.floor(total / 100) % 60;
        const min = Math.floor(total / 6000);
        const p = n => n.toString().padStart(2, "0");
        return `${p(min)}:${p(sec)}.${p(cs)}`;
    }

    ColumnLayout {
        anchors {
            fill: parent
            margins: 12
        }
        spacing: 12

        // ── Mode Switcher ─────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 40
            radius: Appearance.rounding.full
            color: Appearance.colors.colLayer2
            border.width: 1
            border.color: Appearance.colors.colLayer0Border

            RowLayout {
                anchors {
                    fill: parent
                    margins: 4
                }
                spacing: 4

                Repeater {
                    model: [
                        { key: "pomodoro", label: Translation.tr("Pomodoro"), icon: "local_cafe" },
                        { key: "countdown", label: Translation.tr("Countdown"), icon: "hourglass_bottom" },
                        { key: "stopwatch", label: Translation.tr("Stopwatch"), icon: "timer" }
                    ]
                    delegate: RippleButton {
                        required property var modelData
                        readonly property bool selected: root.mode === modelData.key
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        buttonRadius: Appearance.rounding.full
                        colBackground: selected ? Appearance.colors.colPrimary : "transparent"
                        colBackgroundHover: selected ? Appearance.colors.colPrimary : Appearance.colors.colLayer3
                        onClicked: root.mode = modelData.key

                        contentItem: RowLayout {
                            anchors.centerIn: parent
                            spacing: 5

                            MaterialSymbol {
                                text: modelData.icon
                                fill: selected ? 1 : 0
                                iconSize: 16
                                color: selected ? Appearance.colors.colOnPrimary : Appearance.colors.colSubtext
                            }

                            StyledText {
                                text: modelData.label
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                font.weight: selected ? Font.DemiBold : Font.Normal
                                color: selected ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1
                            }
                        }
                    }
                }
            }
        }

        // ── Main Display Card ─────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Appearance.rounding.normal
            color: Appearance.colors.colLayer2
            border.width: 1
            border.color: Appearance.colors.colLayer0Border

            // ── POMODORO ──
            ColumnLayout {
                visible: root.mode === "pomodoro"
                anchors {
                    fill: parent
                    margins: 16
                }
                spacing: 16

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 8

                    Rectangle {
                        implicitWidth: phaseRow.implicitWidth + 18
                        implicitHeight: 28
                        radius: Appearance.rounding.full
                        color: TimerService.pomodoroBreak
                            ? Appearance.colors.colTertiaryContainer
                            : Appearance.colors.colPrimaryContainer

                        RowLayout {
                            id: phaseRow
                            anchors.centerIn: parent
                            spacing: 6

                            MaterialSymbol {
                                text: TimerService.pomodoroBreak ? "coffee" : "bolt"
                                fill: 1
                                iconSize: 16
                                color: TimerService.pomodoroBreak
                                    ? Appearance.colors.colOnTertiaryContainer
                                    : Appearance.colors.colOnPrimaryContainer
                            }

                            StyledText {
                                text: TimerService.pomodoroLongBreak
                                    ? Translation.tr("Long Break")
                                    : (TimerService.pomodoroBreak ? Translation.tr("Break") : Translation.tr("Focus"))
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                font.weight: Font.DemiBold
                                color: TimerService.pomodoroBreak
                                    ? Appearance.colors.colOnTertiaryContainer
                                    : Appearance.colors.colOnPrimaryContainer
                            }
                        }
                    }

                    Rectangle {
                        implicitWidth: cycleText.implicitWidth + 16
                        implicitHeight: 28
                        radius: Appearance.rounding.full
                        color: Appearance.colors.colLayer1

                        StyledText {
                            id: cycleText
                            anchors.centerIn: parent
                            text: Translation.tr("Cycle %1/%2").arg(TimerService.pomodoroCycle + 1).arg(TimerService.cyclesBeforeLongBreak)
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colSubtext
                        }
                    }
                }

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 210
                    implicitHeight: 210

                    CircularProgress {
                        anchors.centerIn: parent
                        implicitSize: 210
                        lineWidth: 10
                        colPrimary: TimerService.pomodoroBreak ? Appearance.colors.colTertiary : Appearance.colors.colPrimary
                        colSecondary: Appearance.colors.colLayer1
                        value: TimerService.pomodoroLapDuration > 0
                            ? Math.max(0, Math.min(1, TimerService.pomodoroSecondsLeft / TimerService.pomodoroLapDuration))
                            : 0
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 2

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: TimerService.formatSeconds(TimerService.pomodoroSecondsLeft)
                            font.family: Appearance.font.family.numbers
                            font.pixelSize: 42
                            font.weight: Font.Bold
                            color: Appearance.colors.colOnLayer0
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: TimerService.pomodoroRunning ? Translation.tr("Running") : Translation.tr("Paused")
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colSubtext
                        }
                    }
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 10

                    RippleButton {
                        implicitWidth: 132
                        implicitHeight: 42
                        buttonRadius: Appearance.rounding.full
                        colBackground: Appearance.colors.colPrimary
                        colBackgroundHover: Qt.lighter(Appearance.colors.colPrimary, 1.08)
                        onClicked: TimerService.togglePomodoro()

                        contentItem: RowLayout {
                            anchors.centerIn: parent
                            spacing: 6

                            MaterialSymbol {
                                text: TimerService.pomodoroRunning ? "pause" : "play_arrow"
                                fill: 1
                                iconSize: 22
                                color: Appearance.colors.colOnPrimary
                            }

                            StyledText {
                                text: TimerService.pomodoroRunning ? Translation.tr("Pause") : Translation.tr("Start")
                                font.pixelSize: Appearance.font.pixelSize.normal
                                font.weight: Font.DemiBold
                                color: Appearance.colors.colOnPrimary
                            }
                        }
                    }

                    RippleButton {
                        implicitWidth: 42
                        implicitHeight: 42
                        buttonRadius: Appearance.rounding.full
                        colBackground: Appearance.colors.colLayer1
                        colBackgroundHover: Appearance.colors.colLayer3
                        onClicked: TimerService.resetPomodoro()
                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "restart_alt"
                            iconSize: 20
                            color: Appearance.colors.colOnLayer1
                        }
                        StyledToolTip { text: Translation.tr("Reset") }
                    }
                }

                // Quick focus/break presets
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 6

                    Repeater {
                        model: [
                            { f: 25, b: 5, label: "25 / 5" },
                            { f: 45, b: 10, label: "45 / 10" },
                            { f: 50, b: 10, label: "50 / 10" }
                        ]
                        delegate: RippleButton {
                            required property var modelData
                            readonly property bool activePreset: Config.options.time.pomodoro.focus === modelData.f * 60
                                && Config.options.time.pomodoro.breakTime === modelData.b * 60
                            implicitWidth: presetTxt.implicitWidth + 20
                            implicitHeight: 30
                            buttonRadius: Appearance.rounding.full
                            colBackground: activePreset ? Appearance.colors.colSecondaryContainer : Appearance.colors.colLayer1
                            colBackgroundHover: Appearance.colors.colLayer3
                            onClicked: {
                                Config.options.time.pomodoro.focus = modelData.f * 60;
                                Config.options.time.pomodoro.breakTime = modelData.b * 60;
                                if (!TimerService.pomodoroRunning) TimerService.resetPomodoro();
                            }
                            contentItem: StyledText {
                                id: presetTxt
                                anchors.centerIn: parent
                                text: modelData.label
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: activePreset ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colSubtext
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }

            // ── COUNTDOWN ──
            ColumnLayout {
                visible: root.mode === "countdown"
                anchors {
                    fill: parent
                    margins: 16
                }
                spacing: 16

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 210
                    implicitHeight: 210

                    CircularProgress {
                        anchors.centerIn: parent
                        implicitSize: 210
                        lineWidth: 10
                        colPrimary: Appearance.colors.colSecondary
                        colSecondary: Appearance.colors.colLayer1
                        value: TimerService.countdownDuration > 0
                            ? Math.max(0, Math.min(1, TimerService.countdownSecondsLeft / TimerService.countdownDuration))
                            : 0
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 2

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: TimerService.formatSeconds(TimerService.countdownSecondsLeft)
                            font.family: Appearance.font.family.numbers
                            font.pixelSize: 42
                            font.weight: Font.Bold
                            color: Appearance.colors.colOnLayer0
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: TimerService.countdownRunning ? Translation.tr("Counting down") : Translation.tr("Ready")
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colSubtext
                        }
                    }
                }

                // Quick add minutes
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 6

                    Repeater {
                        model: [1, 5, 10, 25]
                        delegate: RippleButton {
                            required property int modelData
                            implicitWidth: 52
                            implicitHeight: 32
                            buttonRadius: Appearance.rounding.full
                            colBackground: Appearance.colors.colLayer1
                            colBackgroundHover: Appearance.colors.colLayer3
                            onClicked: TimerService.addCountdownMinutes(modelData)
                            contentItem: StyledText {
                                anchors.centerIn: parent
                                text: `+${modelData}m`
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                font.weight: Font.Medium
                                color: Appearance.colors.colOnLayer1
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 10

                    RippleButton {
                        implicitWidth: 132
                        implicitHeight: 42
                        buttonRadius: Appearance.rounding.full
                        colBackground: TimerService.countdownDuration > 0 ? Appearance.colors.colSecondary : Appearance.colors.colLayer1
                        colBackgroundHover: TimerService.countdownDuration > 0 ? Qt.lighter(Appearance.colors.colSecondary, 1.08) : Appearance.colors.colLayer1
                        onClicked: TimerService.toggleCountdown()

                        contentItem: RowLayout {
                            anchors.centerIn: parent
                            spacing: 6

                            MaterialSymbol {
                                text: TimerService.countdownRunning ? "pause" : "play_arrow"
                                fill: 1
                                iconSize: 22
                                color: TimerService.countdownDuration > 0 ? Appearance.colors.colOnSecondary : Appearance.colors.colSubtext
                            }

                            StyledText {
                                text: TimerService.countdownRunning ? Translation.tr("Pause") : Translation.tr("Start")
                                font.pixelSize: Appearance.font.pixelSize.normal
                                font.weight: Font.DemiBold
                                color: TimerService.countdownDuration > 0 ? Appearance.colors.colOnSecondary : Appearance.colors.colSubtext
                            }
                        }
                    }

                    RippleButton {
                        implicitWidth: 42
                        implicitHeight: 42
                        buttonRadius: Appearance.rounding.full
                        colBackground: Appearance.colors.colLayer1
                        colBackgroundHover: Appearance.colors.colLayer3
                        onClicked: TimerService.resetCountdown()
                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "restart_alt"
                            iconSize: 20
                            color: Appearance.colors.colOnLayer1
                        }
                        StyledToolTip { text: Translation.tr("Reset") }
                    }
                }

                Item { Layout.fillHeight: true }
            }

            // ── STOPWATCH ──
            ColumnLayout {
                visible: root.mode === "stopwatch"
                anchors {
                    fill: parent
                    margins: 16
                }
                spacing: 14

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 16
                    text: root.formatStopwatch(TimerService.stopwatchTime)
                    font.family: Appearance.font.family.numbers
                    font.pixelSize: 44
                    font.weight: Font.Bold
                    color: Appearance.colors.colOnLayer0
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 10

                    RippleButton {
                        implicitWidth: 124
                        implicitHeight: 42
                        buttonRadius: Appearance.rounding.full
                        colBackground: Appearance.colors.colPrimary
                        colBackgroundHover: Qt.lighter(Appearance.colors.colPrimary, 1.08)
                        onClicked: TimerService.toggleStopwatch()

                        contentItem: RowLayout {
                            anchors.centerIn: parent
                            spacing: 6

                            MaterialSymbol {
                                text: TimerService.stopwatchRunning ? "pause" : "play_arrow"
                                fill: 1
                                iconSize: 22
                                color: Appearance.colors.colOnPrimary
                            }

                            StyledText {
                                text: TimerService.stopwatchRunning ? Translation.tr("Pause") : Translation.tr("Start")
                                font.pixelSize: Appearance.font.pixelSize.normal
                                font.weight: Font.DemiBold
                                color: Appearance.colors.colOnPrimary
                            }
                        }
                    }

                    RippleButton {
                        implicitWidth: 42
                        implicitHeight: 42
                        buttonRadius: Appearance.rounding.full
                        colBackground: Appearance.colors.colSecondaryContainer
                        colBackgroundHover: Appearance.colors.colLayer3
                        enabled: TimerService.stopwatchRunning
                        onClicked: TimerService.stopwatchRecordLap()
                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "flag"
                            iconSize: 20
                            color: Appearance.colors.colOnSecondaryContainer
                        }
                        StyledToolTip { text: Translation.tr("Lap") }
                    }

                    RippleButton {
                        implicitWidth: 42
                        implicitHeight: 42
                        buttonRadius: Appearance.rounding.full
                        colBackground: Appearance.colors.colLayer1
                        colBackgroundHover: Appearance.colors.colLayer3
                        onClicked: TimerService.stopwatchReset()
                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "restart_alt"
                            iconSize: 20
                            color: Appearance.colors.colOnLayer1
                        }
                        StyledToolTip { text: Translation.tr("Reset") }
                    }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: (TimerService.stopwatchLaps ?? []).slice().reverse()

                    delegate: Rectangle {
                        required property int modelData
                        required property int index
                        readonly property int lapNum: (TimerService.stopwatchLaps?.length ?? 0) - index
                        width: ListView.view.width
                        implicitHeight: 34
                        radius: Appearance.rounding.small
                        color: Appearance.colors.colLayer1

                        RowLayout {
                            anchors {
                                fill: parent
                                leftMargin: 12
                                rightMargin: 12
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: Translation.tr("Lap %1").arg(lapNum)
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colSubtext
                            }
                            StyledText {
                                text: root.formatStopwatch(modelData)
                                font.family: Appearance.font.family.numbers
                                font.pixelSize: Appearance.font.pixelSize.small
                                font.weight: Font.Medium
                                color: Appearance.colors.colOnLayer1
                            }
                        }
                    }
                }
            }
        }
    }
}
