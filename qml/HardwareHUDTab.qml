import QtQuick
import QtQuick.Controls
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami
import Island

Item {
    id: hudTab
    implicitWidth: 600
    implicitHeight: 390

    readonly property var mon: typeof HardwareMonitor !== "undefined" ? HardwareMonitor : null

    Component.onCompleted: {
        if (mon && typeof mon.activeMode !== "undefined") {
            mon.activeMode = true
        }
    }

    Component.onDestruction: {
        if (mon && typeof mon.activeMode !== "undefined") {
            mon.activeMode = false
        }
    }

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        // Top Row: CPU & GPU & RAM Summary Cards
        Row {
            width: parent.width
            spacing: 10

            // CPU Card
            Rectangle {
                width: (parent.width - 20) / 3
                height: 94
                radius: 12
                color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
                border.color: Qt.rgba(1, 1, 1, 0.1)

                Column {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 4

                    Row {
                        width: parent.width
                        spacing: 6
                        Kirigami.Icon {
                            width: 16
                            height: 16
                            source: "cpu"
                            color: "#38bdf8"
                        }
                        Text {
                            text: "CPU"
                            color: palette.windowText
                            font.weight: Font.DemiBold
                            font.pixelSize: 13
                        }
                        Item {
                            width: Math.max(0, parent.width - 16 - 30 - cpuTempText.implicitWidth - 18)
                        }
                        Text {
                            id: cpuTempText
                            text: mon && mon.cpuTemp > 0 ? mon.cpuTemp + "°C" : (mon ? mon.cpuFreqMHz + " MHz" : "")
                            color: mon && mon.cpuTemp > 80 ? "#ef4444" : palette.placeholderText
                            font.pixelSize: 11
                        }
                    }

                    Text {
                        text: Math.round(mon.cpuUsage) + "%"
                        color: mon.cpuUsage > 85 ? "#ef4444" : (mon.cpuUsage > 50 ? "#f59e0b" : "#38bdf8")
                        font.pixelSize: 22
                        font.weight: Font.Bold
                    }

                    // Mini Core visualizer
                    Row {
                        spacing: 2
                        Repeater {
                            model: Math.min(mon.cpuCores.length, 12)
                            Rectangle {
                                width: 9
                                height: 5
                                radius: 2
                                readonly property real usage: mon.cpuCores[index] || 0
                                color: usage > 75 ? "#ef4444" : (usage > 30 ? "#38bdf8" : Qt.rgba(1, 1, 1, 0.15))
                            }
                        }
                    }
                }
            }

            // GPU Card
            Rectangle {
                width: (parent.width - 20) / 3
                height: 94
                radius: 12
                color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
                border.color: Qt.rgba(1, 1, 1, 0.1)

                Column {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 4

                    Row {
                        width: parent.width
                        spacing: 6
                        Kirigami.Icon {
                            width: 16
                            height: 16
                            source: "video-card"
                            color: "#a855f7"
                        }
                        Text {
                            text: "GPU"
                            color: palette.windowText
                            font.weight: Font.DemiBold
                            font.pixelSize: 13
                        }
                        Item {
                            width: Math.max(0, parent.width - 16 - 32 - gpuVramText.implicitWidth - 18)
                        }
                        Text {
                            id: gpuVramText
                            text: mon && mon.gpuVramTotalMB > 0 ? (mon.gpuVramUsedMB + "M") : "Active"
                            color: palette.placeholderText
                            font.pixelSize: 11
                        }
                    }

                    Text {
                        text: Math.round(mon.gpuUsage) + "%"
                        color: mon.gpuUsage > 80 ? "#ef4444" : "#a855f7"
                        font.pixelSize: 22
                        font.weight: Font.Bold
                    }

                    QQC.ProgressBar {
                        width: parent.width
                        height: 5
                        value: mon.gpuUsage / 100.0
                    }
                }
            }

            // RAM Card
            Rectangle {
                width: (parent.width - 20) / 3
                height: 94
                radius: 12
                color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
                border.color: Qt.rgba(1, 1, 1, 0.1)

                Column {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 4

                    Row {
                        width: parent.width
                        spacing: 6
                        Kirigami.Icon {
                            width: 16
                            height: 16
                            source: "memory"
                            color: "#10b981"
                        }
                        Text {
                            text: "RAM"
                            color: palette.windowText
                            font.weight: Font.DemiBold
                            font.pixelSize: 13
                        }
                        Item {
                            width: Math.max(0, parent.width - 16 - 32 - ramText.implicitWidth - 18)
                        }
                        Text {
                            id: ramText
                            text: mon ? mon.ramUsedGB + " / " + mon.ramTotalGB + "G" : ""
                            color: palette.placeholderText
                            font.pixelSize: 11
                        }
                    }

                    Text {
                        text: Math.round(mon.ramPercent) + "%"
                        color: mon.ramPercent > 85 ? "#ef4444" : "#10b981"
                        font.pixelSize: 22
                        font.weight: Font.Bold
                    }

                    QQC.ProgressBar {
                        width: parent.width
                        height: 5
                        value: mon.ramPercent / 100.0
                    }
                }
            }
        }

        // Middle Row: Network Speedometer & Disk & Battery Wattage
        Row {
            width: parent.width
            spacing: 10

            // Network Throughput Card
            Rectangle {
                width: (parent.width - 10) / 2
                height: 84
                radius: 12
                color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
                border.color: Qt.rgba(1, 1, 1, 0.1)

                Column {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 6

                    Row {
                        spacing: 6
                        Kirigami.Icon {
                            width: 15
                            height: 15
                            source: "network-wired"
                            color: "#06b6d4"
                        }
                        Text {
                            text: "Network Throughput"
                            color: palette.windowText
                            font.weight: Font.DemiBold
                            font.pixelSize: 12
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: 14

                        Row {
                            spacing: 4
                            Text { text: "↓"; color: "#10b981"; font.bold: true; font.pixelSize: 14 }
                            Text {
                                text: mon.netDownloadFormatted.length > 0 ? mon.netDownloadFormatted : "0 KB/s"
                                color: palette.windowText
                                font.weight: Font.DemiBold
                                font.pixelSize: 13
                            }
                        }

                        Row {
                            spacing: 4
                            Text { text: "↑"; color: "#38bdf8"; font.bold: true; font.pixelSize: 14 }
                            Text {
                                text: mon.netUploadFormatted.length > 0 ? mon.netUploadFormatted : "0 KB/s"
                                color: palette.windowText
                                font.weight: Font.DemiBold
                                font.pixelSize: 13
                            }
                        }
                    }
                }
            }

            // Power & Wattage Card
            Rectangle {
                width: (parent.width - 10) / 2
                height: 84
                radius: 12
                color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
                border.color: Qt.rgba(1, 1, 1, 0.1)

                Column {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 6

                    Row {
                        spacing: 6
                        Kirigami.Icon {
                            width: 15
                            height: 15
                            source: "battery-charging"
                            color: "#f59e0b"
                        }
                        Text {
                            text: "Power Profile & Discharge"
                            color: palette.windowText
                            font.weight: Font.DemiBold
                            font.pixelSize: 12
                        }
                        Text {
                            visible: mon.batteryWatts !== 0
                            text: (mon.batteryWatts > 0 ? "+" : "") + mon.batteryWatts + "W"
                            color: mon.batteryWatts > 0 ? "#10b981" : "#f59e0b"
                            font.bold: true
                            font.pixelSize: 12
                        }
                    }

                    // Power Profiles Switcher
                    Row {
                        spacing: 6
                        Repeater {
                            model: ["performance", "balanced", "power-saver", "keep-awake"]
                            delegate: Rectangle {
                                width: modelData === "keep-awake" ? 82 : 72
                                height: 26
                                radius: 13
                                readonly property bool active: mon && (mon.powerProfile === modelData || (modelData === "keep-awake" && mon.keepAwake))
                                color: active ? (modelData === "keep-awake" ? "#38bdf8" : "#f59e0b") : Qt.rgba(1, 1, 1, 0.08)
                                border.color: active ? (modelData === "keep-awake" ? "#38bdf8" : "#f59e0b") : Qt.rgba(1, 1, 1, 0.15)

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData === "power-saver" ? "Saver" : (modelData === "keep-awake" ? "Awake" : (modelData.charAt(0).toUpperCase() + modelData.slice(1)))
                                    color: active ? "#000000" : palette.windowText
                                    font.pixelSize: 11
                                    font.weight: active ? Font.Bold : Font.Normal
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: if (mon) mon.setPowerProfile(modelData)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Quick System & Desktop Power Actions & Status Bar
        Rectangle {
            width: parent.width
            height: 64
            radius: 12
            color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
            border.color: Qt.rgba(1, 1, 1, 0.1)

            Row {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 10

                // Quick Buttons
                Row {
                    spacing: 8
                    Button {
                        text: "Kill App"
                        icon.name: "process-stop"
                        onClicked: if (mon) mon.killWindow()
                    }
                    Button {
                        text: "Restart Plasma"
                        icon.name: "view-refresh"
                        onClicked: if (mon) mon.restartPlasma()
                    }
                    Button {
                        text: "Flush RAM"
                        icon.name: "edit-clear-all"
                        onClicked: if (mon) mon.dropCaches()
                    }
                    Button {
                        text: "Lock"
                        icon.name: "system-lock-screen"
                        onClicked: if (mon) mon.lockScreen()
                    }
                    Button {
                        text: "Sleep"
                        icon.name: "system-suspend"
                        onClicked: if (mon) mon.sleepSystem()
                    }
                }

                Item {
                    width: Math.max(8, parent.width - 450 - statusInfoCol.implicitWidth)
                }

                // Linux Uptime & Load Average Badge
                Column {
                    id: statusInfoCol
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Row {
                        spacing: 4
                        Kirigami.Icon {
                            width: 13
                            height: 13
                            source: "chronometer"
                            color: palette.placeholderText
                        }
                        Text {
                            text: "Up: " + (mon ? mon.uptimeFormatted : "")
                            color: palette.windowText
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                    }
                    Row {
                        spacing: 4
                        Kirigami.Icon {
                            width: 13
                            height: 13
                            source: "utilities-system-monitor"
                            color: palette.placeholderText
                        }
                        Text {
                            text: "Load: " + (mon ? mon.loadAverage : "")
                            color: palette.placeholderText
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
    }
}
