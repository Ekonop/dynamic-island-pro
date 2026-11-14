import QtQuick
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami

Rectangle {
    id: card

    property var watcher: null
    readonly property bool active: watcher ? watcher.active : false
    readonly property string ssid: watcher ? watcher.ssid : "Hotspot-Shared"
    readonly property int clientCount: watcher ? watcher.clientCount : 0
    readonly property string speedFormatted: watcher ? watcher.speedFormatted : "0 B/s"
    readonly property bool privacyActive: watcher ? watcher.privacyActive : false
    readonly property int threatCount: watcher ? watcher.threatCount : 0

    width: 200
    implicitHeight: col.implicitHeight + 24
    radius: 16
    color: palette.base
    border.color: card.active ? (card.threatCount > 0 ? "#7f1d1d" : (card.privacyActive ? "#065f46" : palette.button)) : palette.button
    border.width: (card.threatCount > 0 || card.privacyActive) ? 1.5 : 1

    signal openDashboard()
    signal privacyToggled()

    Column {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 10

        // 1. Header: Icon, Name & Status Dot
        Row {
            width: parent.width
            spacing: 8

            Rectangle {
                width: 26
                height: 26
                radius: 8
                color: card.active ? (card.privacyActive ? "#064e3b" : "#0c4a6e") : palette.button
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 14
                    height: 14
                    source: "network-wireless-hotspot-symbolic"
                    color: card.active ? (card.privacyActive ? "#34d399" : "#38bdf8") : palette.placeholderText
                    isMask: true
                }
            }

            Column {
                width: parent.width - 34 - 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Row {
                    spacing: 5
                    Text {
                        text: "Hotspot Hub"
                        color: palette.windowText
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 6
                        height: 6
                        radius: 3
                        color: card.active ? "#10b981" : palette.mid
                    }
                }

                Text {
                    text: card.active ? (card.clientCount + (card.clientCount === 1 ? " client" : " clients")) : "Hotspot Inactive"
                    color: palette.placeholderText
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
            }
        }

        // 2. Speed Throughput Metric
        Rectangle {
            width: parent.width
            height: 38
            radius: 10
            color: palette.window
            border.color: palette.button
            border.width: 1

            Column {
                anchors.centerIn: parent
                spacing: 1

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: card.active ? card.speedFormatted : "0 B/s"
                    color: card.active ? palette.windowText : palette.placeholderText
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "ap0 Throughput"
                    color: palette.placeholderText
                    font.pixelSize: 9
                }
            }
        }

        // 3. Security & Threat Status
        Row {
            width: parent.width
            spacing: 6

            Kirigami.Icon {
                anchors.verticalCenter: parent.verticalCenter
                width: 13
                height: 13
                source: card.threatCount > 0 ? "dialog-warning-symbolic" : "security-high-symbolic"
                color: card.threatCount > 0 ? "#f43f5e" : (card.privacyActive ? "#10b981" : palette.placeholderText)
                isMask: true
            }

            Text {
                width: parent.width - 19
                text: card.threatCount > 0 ? "Threat Flagged" : (card.privacyActive ? "Shield & VPN Active" : "Direct Routing")
                color: card.threatCount > 0 ? "#f43f5e" : (card.privacyActive ? "#10b981" : palette.placeholderText)
                font.pixelSize: 10
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
        }

        // 4. Action Buttons (Privacy Mode & Inspect Dashboard)
        Row {
            width: parent.width
            spacing: 6

            // Privacy Mode Button
            Rectangle {
                width: (parent.width - 6) / 2
                height: 26
                radius: 6
                color: card.privacyActive ? "#064e3b" : palette.button
                border.color: card.privacyActive ? "#059669" : "transparent"
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: card.privacyActive ? "Shield: ON" : "Shield: OFF"
                    color: card.privacyActive ? "#6ee7b7" : palette.windowText
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (card.watcher) card.watcher.togglePrivacy();
                        card.privacyToggled();
                    }
                }
            }

            // Inspect Dashboard Button
            Rectangle {
                width: (parent.width - 6) / 2
                height: 26
                radius: 6
                color: palette.button

                Text {
                    anchors.centerIn: parent
                    text: "Inspector"
                    color: palette.windowText
                    font.pixelSize: 10
                    font.weight: Font.Medium
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (card.watcher) card.watcher.openDashboard();
                        card.openDashboard();
                    }
                }
            }
        }
    }
}
