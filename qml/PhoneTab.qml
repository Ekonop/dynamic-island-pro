import QtQuick
import QtQuick.Layouts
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
    readonly property string iosVer: bridge ? bridge.iosVersion : ""

    implicitWidth: 800
    implicitHeight: 380

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        // Top Device Status Card
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 90
            radius: 14
            color: palette.button
            border.color: connected ? (airplay ? "#38bdf8" : palette.accent) : palette.mid
            border.width: 1.5

            RowLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 14

                // Phone Avatar Icon
                Rectangle {
                    Layout.preferredWidth: 54
                    Layout.preferredHeight: 54
                    radius: 12
                    color: connected ? (airplay ? "#0369a1" : palette.accent) : palette.dark

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 28
                        height: 28
                        source: "phone-apple"
                        fallback: "smartphone"
                        color: "#ffffff"
                        isMask: true
                    }
                }

                // Device details
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        spacing: 8
                        Text {
                            text: root.phoneName
                            font.pixelSize: 16
                            font.weight: Font.Bold
                            color: palette.windowText
                        }

                        Rectangle {
                            radius: 4
                            Layout.preferredHeight: 18
                            Layout.preferredWidth: connBadgeText.implicitWidth + 10
                            color: root.connected ? "#0284c7" : "#475569"

                            Text {
                                id: connBadgeText
                                anchors.centerIn: parent
                                text: root.connected ? (root.connType.toUpperCase() + (root.iosVer ? " · iOS " + root.iosVer : "")) : "OFFLINE"
                                color: "#ffffff"
                                font.pixelSize: 9
                                font.weight: Font.Bold
                            }
                        }

                        Rectangle {
                            visible: root.airplay
                            radius: 4
                            Layout.preferredHeight: 18
                            Layout.preferredWidth: airplayBadge.implicitWidth + 10
                            color: "#059669"

                            Text {
                                id: airplayBadge
                                anchors.centerIn: parent
                                text: "AIRPLAY STREAMING"
                                color: "#ffffff"
                                font.pixelSize: 9
                                font.weight: Font.Bold
                            }
                        }
                    }

                    Text {
                        text: root.connected
                              ? (root.connType === "wifi" ? "Connected over Wi-Fi via KDE Connect"
                                 : root.connType === "usb" ? "Connected over Lightning/USB-C Cable"
                                 : "Connected via Wi-Fi & USB Cable")
                              : "Connect via KDE Connect (Wi-Fi) or plug in via USB"
                        font.pixelSize: 11
                        color: palette.placeholderText
                    }
                }

                // Battery Pill
                Rectangle {
                    visible: root.battery >= 0
                    Layout.preferredWidth: 85
                    Layout.preferredHeight: 36
                    radius: 18
                    color: root.battery <= 20 && !root.charging ? "#ef4444" : (root.charging ? "#16a34a" : palette.base)
                    border.color: palette.mid
                    border.width: 1

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 4

                        Kirigami.Icon {
                            width: 16
                            height: 16
                            source: root.charging ? "battery-charging" : "battery"
                            color: (root.battery <= 20 && !root.charging) || root.charging ? "#ffffff" : palette.windowText
                            isMask: true
                        }

                        Text {
                            text: root.battery + "%"
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: (root.battery <= 20 && !root.charging) || root.charging ? "#ffffff" : palette.windowText
                        }
                    }
                }
            }
        }

        // Action Grid
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            rowSpacing: 10
            columnSpacing: 10

            // 1. AirPlay Mirroring Toggle Card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 12
                color: airplayHover.hovered ? palette.base : palette.button
                border.color: root.airplay ? "#38bdf8" : palette.mid
                border.width: root.airplay ? 2 : 1

                HoverHandler { id: airplayHover }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.bridge) root.bridge.toggleAirPlay()
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 12

                    Rectangle {
                        width: 42
                        height: 42
                        radius: 10
                        color: root.airplay ? "#0284c7" : palette.dark

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 22
                            height: 22
                            source: "preferences-desktop-display"
                            color: root.airplay ? "#ffffff" : palette.windowText
                            isMask: true
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: root.airplay ? "Stop AirPlay Mirroring" : "Start AirPlay Mirroring"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: palette.windowText
                        }

                        Text {
                            text: root.airplay
                                  ? "Mirroring active · Tap Stop to disconnect"
                                  : "Swipe iPhone Control Center → Screen Mirroring"
                            font.pixelSize: 10
                            color: palette.placeholderText
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            // 2. Find My iPhone (Ring)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 12
                color: ringHover.hovered ? palette.base : palette.button
                border.color: palette.mid
                border.width: 1
                enabled: root.connected

                HoverHandler { id: ringHover }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: root.connected ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (root.bridge) root.bridge.ringPhone()
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 12

                    Rectangle {
                        width: 42
                        height: 42
                        radius: 10
                        color: palette.dark

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 22
                            height: 22
                            source: "notifications"
                            color: palette.windowText
                            isMask: true
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: "Find My iPhone"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: palette.windowText
                        }

                        Text {
                            text: "Plays loud ring on iPhone even if silenced"
                            font.pixelSize: 10
                            color: palette.placeholderText
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            // 3. Push Clipboard to iPhone
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 12
                color: clipHover.hovered ? palette.base : palette.button
                border.color: palette.mid
                border.width: 1
                enabled: root.connected

                HoverHandler { id: clipHover }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: root.connected ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (root.bridge) root.bridge.sendClipboard()
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 12

                    Rectangle {
                        width: 42
                        height: 42
                        radius: 10
                        color: palette.dark

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 22
                            height: 22
                            source: "edit-paste-symbolic"
                            color: palette.windowText
                            isMask: true
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: "Sync Clipboard"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: palette.windowText
                        }

                        Text {
                            text: "Pushes current desktop clipboard to iPhone"
                            font.pixelSize: 10
                            color: palette.placeholderText
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            // 4. Browse iPhone Photos (Dolphin)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 12
                color: photoHover.hovered ? palette.base : palette.button
                border.color: palette.mid
                border.width: 1

                HoverHandler { id: photoHover }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.bridge) root.bridge.openPhotos()
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 12

                    Rectangle {
                        width: 42
                        height: 42
                        radius: 10
                        color: palette.dark

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 22
                            height: 22
                            source: "folder-pictures-symbolic"
                            color: palette.windowText
                            isMask: true
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: "Browse iPhone Photos"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: palette.windowText
                        }

                        Text {
                            text: "View camera roll directly in Dolphin"
                            font.pixelSize: 10
                            color: palette.placeholderText
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
