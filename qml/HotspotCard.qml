import QtQuick
import org.kde.kirigami as Kirigami
import Island

Rectangle {
    id: card

    width: 200
    implicitHeight: 198
    radius: 14
    color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.62)
    border.width: 1
    border.color: Qt.rgba(palette.windowText.r, palette.windowText.g, palette.windowText.b, 0.10)

    property var watcher: null
    signal openDashboard()

    readonly property bool online: watcher ? watcher.active : false
    readonly property bool hubUp: watcher ? watcher.hubReachable : false
    readonly property color dim: palette.placeholderText
    readonly property color accent: online ? "#22c55e" : "#64748b"
    readonly property color faintFill: Qt.rgba(palette.windowText.r, palette.windowText.g, palette.windowText.b, 0.06)
    readonly property color hairline: Qt.rgba(palette.windowText.r, palette.windowText.g, palette.windowText.b, 0.10)

    Column {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 7

        // Title + on/off state
        Row {
            width: parent.width
            spacing: 7

            Rectangle {
                width: 28
                height: 28
                radius: 9
                color: Qt.rgba(card.online ? 34 / 255 : 100 / 255, card.online ? 197 / 255 : 116 / 255, card.online ? 94 / 255 : 139 / 255, 0.16)

                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 15
                    height: 15
                    source: "network-wireless"
                    color: card.accent
                    isMask: true
                }
            }

            Column {
                width: parent.width - 28 - 7 - stateBadge.width - 7
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0
                Text {
                    text: "Hotspot"
                    color: palette.windowText
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
                Text {
                    width: parent.width
                    text: watcher && watcher.ssid ? watcher.ssid : (card.online ? "Connected" : "Not sharing")
                    color: card.dim
                    font.pixelSize: 9
                    elide: Text.ElideRight
                }
            }

            Rectangle {
                id: stateBadge
                anchors.verticalCenter: parent.verticalCenter
                width: stateText.implicitWidth + 14
                height: 16
                radius: 8
                color: Qt.rgba(card.online ? 34 / 255 : 100 / 255, card.online ? 197 / 255 : 116 / 255, card.online ? 94 / 255 : 139 / 255, 0.16)

                Row {
                    anchors.centerIn: parent
                    spacing: 4
                    Rectangle {
                        width: 5
                        height: 5
                        radius: 2.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: card.accent
                    }
                    Text {
                        id: stateText
                        text: card.online ? "ON" : "OFF"
                        color: card.accent
                        font.pixelSize: 8
                        font.weight: Font.DemiBold
                    }
                }
            }
        }

        // Uplink
        Row {
            width: parent.width
            spacing: 5
            Kirigami.Icon {
                width: 11
                height: 11
                anchors.verticalCenter: parent.verticalCenter
                source: "network-wired"
                color: card.dim
                isMask: true
            }
            Text {
                width: parent.width - 16
                text: watcher && watcher.uplink ? watcher.uplink : "No uplink"
                color: card.dim
                font.pixelSize: 9
                elide: Text.ElideRight
            }
        }

        // Live throughput
        Row {
            width: parent.width
            spacing: 6

            Rectangle {
                width: (parent.width - parent.spacing) / 2
                height: 38
                radius: 8
                color: card.faintFill

                Column {
                    anchors.centerIn: parent
                    spacing: 0
                    Text {
                        text: "DOWN"
                        color: card.dim
                        font.pixelSize: 7
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: watcher ? watcher.rxText : "–"
                        color: "#38bdf8"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
            }

            Rectangle {
                width: (parent.width - parent.spacing) / 2
                height: 38
                radius: 8
                color: card.faintFill

                Column {
                    anchors.centerIn: parent
                    spacing: 0
                    Text {
                        text: "UP"
                        color: card.dim
                        font.pixelSize: 7
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: watcher ? watcher.txText : "–"
                        color: "#f472b6"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
            }
        }

        // Clients / leases / hub
        Row {
            width: parent.width
            spacing: 5
            Text {
                text: (watcher ? watcher.clientCount : 0) + " clients"
                color: palette.windowText
                font.pixelSize: 9
            }
            Text {
                text: "·"
                color: card.dim
                font.pixelSize: 9
            }
            Text {
                text: (watcher ? watcher.leaseCount : 0) + " leases"
                color: card.dim
                font.pixelSize: 9
            }
            Item { width: Math.max(0, parent.width - 90); height: 1 }
            Text {
                text: card.hubUp ? "hub" : "hub off"
                color: card.hubUp ? "#22c55e" : card.dim
                font.pixelSize: 8
            }
        }

        // Privacy / DNS / tracker status
        Row {
            width: parent.width
            spacing: 4

            Rectangle {
                width: privacyChipText.implicitWidth + 18
                height: 16
                radius: 8
                color: watcher && watcher.privacyActive ? Qt.rgba(34 / 255, 197 / 255, 94 / 255, 0.16) : card.faintFill
                Row {
                    anchors.centerIn: parent
                    spacing: 3
                    Rectangle {
                        width: 5
                        height: 5
                        radius: 2.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: watcher && watcher.privacyActive ? "#22c55e" : card.dim
                    }
                    Text {
                        id: privacyChipText
                        text: "VPN"
                        color: watcher && watcher.privacyActive ? "#22c55e" : card.dim
                        font.pixelSize: 8
                    }
                }
            }

            Rectangle {
                width: dohChipText.implicitWidth + 18
                height: 16
                radius: 8
                color: watcher && watcher.dohActive ? Qt.rgba(56 / 255, 189 / 255, 248 / 255, 0.16) : card.faintFill
                Row {
                    anchors.centerIn: parent
                    spacing: 3
                    Rectangle {
                        width: 5
                        height: 5
                        radius: 2.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: watcher && watcher.dohActive ? "#38bdf8" : card.dim
                    }
                    Text {
                        id: dohChipText
                        text: "DoH"
                        color: watcher && watcher.dohActive ? "#38bdf8" : card.dim
                        font.pixelSize: 8
                    }
                }
            }

            Rectangle {
                width: trackerChipText.implicitWidth + 18
                height: 16
                radius: 8
                color: watcher && watcher.trackerBlocking ? Qt.rgba(167 / 255, 139 / 255, 250 / 255, 0.16) : card.faintFill
                Row {
                    anchors.centerIn: parent
                    spacing: 3
                    Rectangle {
                        width: 5
                        height: 5
                        radius: 2.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: watcher && watcher.trackerBlocking ? "#a78bfa" : card.dim
                    }
                    Text {
                        id: trackerChipText
                        text: watcher && watcher.blockedDomains > 0 ? "Trackers " + watcher.blockedDomains : "Trackers"
                        color: watcher && watcher.trackerBlocking ? "#a78bfa" : card.dim
                        font.pixelSize: 8
                    }
                }
            }
        }

        // Privacy switch + dashboard link
        Row {
            width: parent.width
            spacing: 6

            Text {
                id: privacyLabel
                anchors.verticalCenter: parent.verticalCenter
                text: "Privacy"
                color: card.dim
                font.pixelSize: 9
            }

            Rectangle {
                id: privacySwitch
                width: 28
                height: 16
                radius: 8
                anchors.verticalCenter: parent.verticalCenter
                opacity: watcher && watcher.busy ? 0.5 : 1
                color: watcher && watcher.privacyActive ? "#22c55e" : Qt.rgba(palette.windowText.r, palette.windowText.g, palette.windowText.b, 0.18)

                Rectangle {
                    width: 12
                    height: 12
                    radius: 6
                    y: 2
                    x: watcher && watcher.privacyActive ? parent.width - width - 2 : 2
                    color: "#ffffff"
                    Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: watcher && !watcher.busy
                    cursorShape: Qt.PointingHandCursor
                    onClicked: watcher.togglePrivacy()
                }
            }

            Item { width: Math.max(0, parent.width - privacyLabel.width - privacySwitch.width - dashboardLinkItem.width - 3 * parent.spacing); height: 1 }

            Item {
                id: dashboardLinkItem
                width: dashboardLink.implicitWidth
                height: dashboardLink.implicitHeight
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    id: dashboardLink
                    text: "Dashboard ›"
                    color: linkMouse.containsMouse ? palette.windowText : card.dim
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: linkMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.openDashboard()
                }
            }
        }
    }
}
