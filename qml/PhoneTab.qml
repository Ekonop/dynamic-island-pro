import QtQuick
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami
import "logic.js" as L

Item {
    id: root

    property var bridge: null

    readonly property bool connected: bridge ? bridge.connected : false
    readonly property string phoneName: bridge ? bridge.name : "No iPhone connected"
    readonly property int battery: bridge ? bridge.battery : -1
    readonly property bool charging: bridge ? bridge.charging : false
    readonly property string connType: bridge ? bridge.connectionType : "none"
    readonly property bool airplay: bridge ? bridge.airplayActive : false
    readonly property bool airplayAudio: bridge ? bridge.airplayAudioActive : false
    readonly property bool mirroring: bridge ? bridge.screenMirroringActive : false
    readonly property string iosVer: bridge ? bridge.iosVersion : ""

    implicitWidth: 800
    implicitHeight: 330

    Column {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        // 1. Top Device Status Bar (Height: 50px)
        Rectangle {
            width: parent.width
            height: 50
            radius: 12
            color: palette.button
            border.color: root.connected ? (root.airplay ? "#38bdf8" : palette.accent) : palette.mid
            border.width: 1

            Row {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 12

                // Phone Avatar Icon
                Rectangle {
                    width: 32
                    height: 32
                    radius: 8
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.connected ? (root.airplay ? "#0369a1" : palette.accent) : palette.dark

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        source: "phone-apple"
                        fallback: "smartphone"
                        color: "#ffffff"
                        isMask: true
                    }
                }

                // Device details
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    width: parent.width - 32 - 12 - (root.battery >= 0 ? 80 : 0) - (connPill.width + 12)

                    Row {
                        spacing: 8
                        Text {
                            text: root.phoneName
                            font.pixelSize: 14
                            font.weight: Font.Bold
                            color: palette.windowText
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        text: root.connected
                              ? (root.connType === "wifi" ? "Connected over Wi-Fi (KDE Connect)"
                                 : root.connType === "usb" ? "Connected over Lightning/USB-C Cable"
                                 : root.connType === "tether" ? "Connected via Tether (iMessage & Calls)"
                                 : "Connected via Wi-Fi & USB Cable")
                              : "Connect via KDE Connect (Wi-Fi), Tether, or plug in via USB"
                        font.pixelSize: 10
                        color: palette.placeholderText
                        elide: Text.ElideRight
                    }
                }

                // Connection Badge Pill
                Rectangle {
                    id: connPill
                    anchors.verticalCenter: parent.verticalCenter
                    radius: 6
                    height: 22
                    width: connBadgeText.implicitWidth + 12
                    color: root.connected ? "#0284c7" : "#475569"

                    Text {
                        id: connBadgeText
                        anchors.centerIn: parent
                        text: root.connected ? (root.connType.toUpperCase() + (root.iosVer ? " · iOS " + root.iosVer : "")) : "OFFLINE"
                        color: "#ffffff"
                        font.pixelSize: 10
                        font.weight: Font.Bold
                    }
                }

                // Battery Pill (if available)
                Rectangle {
                    visible: root.battery >= 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: 68
                    height: 24
                    radius: 12
                    color: root.battery <= 20 && !root.charging ? "#ef4444" : (root.charging ? "#16a34a" : palette.base)
                    border.color: palette.mid
                    border.width: 1

                    Row {
                        anchors.centerIn: parent
                        spacing: 4

                        Kirigami.Icon {
                            width: 13
                            height: 13
                            source: root.charging ? "battery-charging" : "battery"
                            color: (root.battery <= 20 && !root.charging) || root.charging ? "#ffffff" : palette.windowText
                            isMask: true
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: root.battery + "%"
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: (root.battery <= 20 && !root.charging) || root.charging ? "#ffffff" : palette.windowText
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }
        }

        // 2. AirPlay & Mirroring Hero Controls Row (Height: 84px)
        Row {
            width: parent.width
            spacing: 10

            // Card 1: AirPlay Audio
            Rectangle {
                width: (parent.width - 10) / 2
                height: 84
                radius: 12
                color: audioHover.hovered ? palette.base : palette.button
                border.color: root.airplayAudio ? "#22c55e" : palette.mid
                border.width: root.airplayAudio ? 2 : 1

                HoverHandler { id: audioHover }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.bridge) root.bridge.toggleAirPlayAudio()
                }

                Row {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    // Icon Badge
                    Rectangle {
                        width: 44
                        height: 44
                        radius: 10
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.airplayAudio ? "#15803d" : palette.dark

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 24
                            height: 24
                            source: "audio-speakers-symbolic"
                            fallback: "audio-volume-high"
                            color: root.airplayAudio ? "#ffffff" : palette.windowText
                            isMask: true
                        }
                    }

                    // Text Info
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 44 - 12 - 70 - 12
                        spacing: 3

                        Text {
                            text: "AirPlay Audio"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            color: palette.windowText
                        }

                        Text {
                            text: root.airplayAudio
                                  ? "Hi-Fi PipeWire · No window"
                                  : "Stream Apple Music & Spotify"
                            font.pixelSize: 11
                            color: root.airplayAudio ? "#4ade80" : palette.placeholderText
                            elide: Text.ElideRight
                        }
                    }

                    // iOS Style Toggle Switch
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 58
                        height: 28
                        radius: 14
                        color: root.airplayAudio ? "#16a34a" : "#334155"

                        Behavior on color { ColorAnimation { duration: 150 } }

                        Rectangle {
                            width: 22
                            height: 22
                            radius: 11
                            anchors.verticalCenter: parent.verticalCenter
                            x: root.airplayAudio ? parent.width - 25 : 3
                            color: "#ffffff"

                            Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        }

                        Text {
                            anchors.centerIn: parent
                            anchors.horizontalCenterOffset: root.airplayAudio ? -8 : 8
                            text: root.airplayAudio ? "ON" : "OFF"
                            color: "#ffffff"
                            font.pixelSize: 9
                            font.weight: Font.Bold
                        }
                    }
                }
            }

            // Card 2: Screen Mirroring
            Rectangle {
                width: (parent.width - 10) / 2
                height: 84
                radius: 12
                color: mirrorHover.hovered ? palette.base : palette.button
                border.color: root.mirroring ? "#38bdf8" : palette.mid
                border.width: root.mirroring ? 2 : 1

                HoverHandler { id: mirrorHover }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.bridge) root.bridge.toggleScreenMirroring()
                }

                Row {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    // Icon Badge
                    Rectangle {
                        width: 44
                        height: 44
                        radius: 10
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.mirroring ? "#0284c7" : palette.dark

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 24
                            height: 24
                            source: "preferences-desktop-display"
                            color: root.mirroring ? "#ffffff" : palette.windowText
                            isMask: true
                        }
                    }

                    // Text Info
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 44 - 12 - 70 - 12
                        spacing: 3

                        Text {
                            text: "Screen Mirroring"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            color: palette.windowText
                        }

                        Text {
                            text: root.mirroring
                                  ? "60fps Wayland window active"
                                  : "Mirror iPhone screen at 60fps"
                            font.pixelSize: 11
                            color: root.mirroring ? "#38bdf8" : palette.placeholderText
                            elide: Text.ElideRight
                        }
                    }

                    // iOS Style Toggle Switch
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 58
                        height: 28
                        radius: 14
                        color: root.mirroring ? "#0284c7" : "#334155"

                        Behavior on color { ColorAnimation { duration: 150 } }

                        Rectangle {
                            width: 22
                            height: 22
                            radius: 11
                            anchors.verticalCenter: parent.verticalCenter
                            x: root.mirroring ? parent.width - 25 : 3
                            color: "#ffffff"

                            Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        }

                        Text {
                            anchors.centerIn: parent
                            anchors.horizontalCenterOffset: root.mirroring ? -8 : 8
                            text: root.mirroring ? "ON" : "OFF"
                            color: "#ffffff"
                            font.pixelSize: 9
                            font.weight: Font.Bold
                        }
                    }
                }
            }
        }

        // 3. Quick Action Grid (3 columns x 2 rows, height: 96px)
        Grid {
            width: parent.width
            columns: 3
            rowSpacing: 8
            columnSpacing: 10

            readonly property real tileWidth: (width - 20) / 3

            // 1. Find My iPhone
            Rectangle {
                width: parent.tileWidth
                height: 44
                radius: 10
                color: ringHov.hovered ? palette.base : palette.button
                border.color: palette.mid
                border.width: 1
                enabled: root.connected
                opacity: root.connected ? 1.0 : 0.6

                HoverHandler { id: ringHov }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: root.connected ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (root.bridge) root.bridge.ringPhone()
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        width: 28
                        height: 28
                        radius: 6
                        anchors.verticalCenter: parent.verticalCenter
                        color: palette.dark

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            source: "notifications"
                            color: palette.windowText
                            isMask: true
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            text: "Find My iPhone"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: palette.windowText
                        }
                        Text {
                            text: "Ring loud alert"
                            font.pixelSize: 9
                            color: palette.placeholderText
                        }
                    }
                }
            }

            // 2. Sync Clipboard
            Rectangle {
                width: parent.tileWidth
                height: 44
                radius: 10
                color: clipHov.hovered ? palette.base : palette.button
                border.color: palette.mid
                border.width: 1
                enabled: root.connected
                opacity: root.connected ? 1.0 : 0.6

                HoverHandler { id: clipHov }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: root.connected ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (root.bridge) root.bridge.sendClipboard()
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        width: 28
                        height: 28
                        radius: 6
                        anchors.verticalCenter: parent.verticalCenter
                        color: palette.dark

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            source: "edit-paste"
                            color: palette.windowText
                            isMask: true
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            text: "Sync Clipboard"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: palette.windowText
                        }
                        Text {
                            text: "Push to iPhone"
                            font.pixelSize: 9
                            color: palette.placeholderText
                        }
                    }
                }
            }

            // 3. iMessage & Calls (Tether)
            Rectangle {
                width: parent.tileWidth
                height: 44
                radius: 10
                color: msgHov.hovered ? palette.base : palette.button
                border.color: palette.mid
                border.width: 1

                HoverHandler { id: msgHov }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.bridge) root.bridge.openTether()
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        width: 28
                        height: 28
                        radius: 6
                        anchors.verticalCenter: parent.verticalCenter
                        color: "#0284c7"

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            source: "chat"
                            fallback: "mail-message-new"
                            color: "#ffffff"
                            isMask: true
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            text: "iMessage & Calls"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: palette.windowText
                        }
                        Text {
                            text: "Tether Linux App"
                            font.pixelSize: 9
                            color: palette.placeholderText
                        }
                    }
                }
            }

            // 4. AirDrop (LocalSend)
            Rectangle {
                width: parent.tileWidth
                height: 44
                radius: 10
                color: airdropHov.hovered ? palette.base : palette.button
                border.color: palette.mid
                border.width: 1

                HoverHandler { id: airdropHov }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.bridge) root.bridge.openLocalSend()
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        width: 28
                        height: 28
                        radius: 6
                        anchors.verticalCenter: parent.verticalCenter
                        color: "#059669"

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            source: "network-wireless"
                            color: "#ffffff"
                            isMask: true
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            text: "AirDrop (LocalSend)"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: palette.windowText
                        }
                        Text {
                            text: "Fast file transfer"
                            font.pixelSize: 9
                            color: palette.placeholderText
                        }
                    }
                }
            }

            // 5. Browse Photos
            Rectangle {
                width: parent.tileWidth
                height: 44
                radius: 10
                color: photoHov.hovered ? palette.base : palette.button
                border.color: palette.mid
                border.width: 1

                HoverHandler { id: photoHov }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.bridge) root.bridge.openPhotos()
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        width: 28
                        height: 28
                        radius: 6
                        anchors.verticalCenter: parent.verticalCenter
                        color: palette.dark

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            source: "camera-photo"
                            color: palette.windowText
                            isMask: true
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            text: "Browse Photos"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: palette.windowText
                        }
                        Text {
                            text: "Open camera in Dolphin"
                            font.pixelSize: 9
                            color: palette.placeholderText
                        }
                    }
                }
            }

            // 6. AppleBridge Settings
            Rectangle {
                width: parent.tileWidth
                height: 44
                radius: 10
                color: cfgHov.hovered ? palette.base : palette.button
                border.color: palette.mid
                border.width: 1

                HoverHandler { id: cfgHov }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.bridge) root.bridge.showWindow()
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        width: 28
                        height: 28
                        radius: 6
                        anchors.verticalCenter: parent.verticalCenter
                        color: palette.dark

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            source: "configure"
                            color: palette.windowText
                            isMask: true
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            text: "AppleBridge Hub"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: palette.windowText
                        }
                        Text {
                            text: "Settings & Firewall"
                            font.pixelSize: 9
                            color: palette.placeholderText
                        }
                    }
                }
            }
        }
    }
}
