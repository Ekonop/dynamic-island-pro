import QtQuick
import QtQuick.Controls
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami
import Island

Item {
    id: pomodoroTab
    implicitWidth: 600
    implicitHeight: 390

    readonly property var pomo: PomodoroTimer

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 14

        // Top Status & Mode Selector
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            Repeater {
                model: [
                    { key: "work", label: "Focus (25m)", color: "#ef4444" },
                    { key: "shortBreak", label: "Short Break (5m)", color: "#10b981" },
                    { key: "longBreak", label: "Long Break (15m)", color: "#38bdf8" }
                ]
                delegate: Rectangle {
                    width: 140
                    height: 32
                    radius: 16
                    readonly property bool active: pomo.mode === modelData.key
                    color: active ? modelData.color : Qt.rgba(1, 1, 1, 0.08)
                    border.color: active ? modelData.color : Qt.rgba(1, 1, 1, 0.15)

                    Text {
                        anchors.centerIn: parent
                        text: modelData.label
                        color: active ? "#ffffff" : palette.windowText
                        font.pixelSize: 12
                        font.weight: active ? Font.Bold : Font.Normal
                    }
                }
            }
        }

        // Timer Dial
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 200
            height: 200
            radius: 100
            color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.7)
            border.color: pomo.mode === "work" ? "#ef4444" : (pomo.mode === "shortBreak" ? "#10b981" : "#38bdf8")
            border.width: 4

            Column {
                anchors.centerIn: parent
                spacing: 6

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: pomo.formattedTime
                    color: palette.windowText
                    font.pixelSize: 42
                    font.weight: Font.Bold
                    font.features: { "tnum": 1 }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: pomo.mode === "work" ? "FOCUS SESSION" : (pomo.mode === "shortBreak" ? "SHORT BREAK" : "LONG BREAK")
                    color: pomo.mode === "work" ? "#ef4444" : "#10b981"
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    font.letterSpacing: 1.5
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Round " + pomo.currentRound + " of 4"
                    color: palette.placeholderText
                    font.pixelSize: 11
                }
            }
        }

        // Control Buttons
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 14

            Button {
                width: 100
                height: 38
                text: pomo.running && !pomo.paused ? "Pause" : (pomo.paused ? "Resume" : "Start")
                icon.name: pomo.running && !pomo.paused ? "media-playback-pause" : "media-playback-start"
                onClicked: {
                    if (pomo.running && !pomo.paused) pomo.pause();
                    else if (pomo.paused) pomo.resume();
                    else pomo.start();
                }
            }

            Button {
                width: 90
                height: 38
                text: "Skip"
                icon.name: "media-skip-forward"
                onClicked: pomo.skip()
            }

            Button {
                width: 90
                height: 38
                text: "Reset"
                icon.name: "edit-undo"
                onClicked: pomo.reset()
            }
        }

        // Completed stats footer
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            Kirigami.Icon {
                width: 15
                height: 15
                source: "trophy"
                color: "#f59e0b"
            }
            Text {
                text: "Completed today: " + pomo.completedToday + " sessions"
                color: palette.placeholderText
                font.pixelSize: 12
            }
        }
    }
}
