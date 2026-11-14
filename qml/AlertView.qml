import QtQuick
import org.kde.kirigami as Kirigami

// What the closed pill shows for a moment: a volume or brightness level, a notification, a device, the charger, a picked colour, or a finished job.
Item {
    id: view

    property var alert: null
    property bool shown: false
    // Keeps the last alert on screen while the pill fades back.
    property var a: ({ kind: "" })
    onAlertChanged: if (alert) a = alert
    // A notification's action button, by its key.
    signal buttonClicked(string key)
    readonly property bool hasButtons: a.kind === "notification" && !!a.buttons && a.buttons.length > 0

    anchors.fill: parent
    opacity: shown ? 1 : 0
    visible: opacity > 0
    scale: shown ? 1.0 : (view.a.kind === "zapfast" ? 0.82 : 1.0)
    transformOrigin: Item.Center
    Behavior on opacity {
        SequentialAnimation {
            PauseAnimation { duration: view.shown ? 90 : 0 }
            NumberAnimation { duration: view.shown ? 180 : 90 }
        }
    }
    Behavior on scale {
        NumberAnimation { duration: view.shown ? 220 : 120; easing.type: Easing.OutBack }
    }

    Row {
        visible: view.a.kind === "volume" || view.a.kind === "brightness"
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 10
        Kirigami.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            source: view.a.kind === "brightness" ? "brightness-high-symbolic"
                  : view.a.muted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
            color: palette.windowText
            isMask: true
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 16 - levelText.width - 2 * parent.spacing
            height: 6
            radius: 3
            color: palette.button
            Rectangle {
                width: parent.width * Math.min(1, Math.max(0, (view.a.value || 0) / 100))
                height: parent.height
                radius: 3
                color: view.a.muted ? palette.mid : palette.windowText
                Behavior on width { NumberAnimation { duration: 120 } }
            }
        }
        Text {
            id: levelText
            objectName: "alertLevelText"
            width: 28
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: Math.round(view.a.value || 0)
            color: palette.windowText
            font.pixelSize: 13
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }
    }

    Item {
        objectName: "jobAlert"
        visible: view.a.kind === "job"
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        Kirigami.Icon {
            id: jobIcon
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            source: view.a.ok ? "emblem-success" : "emblem-error"
            color: view.a.ok ? "#30d158" : "#ff6b6b"
            isMask: true
        }
        Column {
            anchors.left: jobIcon.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Text {
                objectName: "jobAlertTitle"
                width: parent.width
                text: view.a.title || ""
                color: view.a.ok ? palette.windowText : "#ff8a8a"
                font.pixelSize: 13
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                objectName: "jobAlertBody"
                width: parent.width
                text: view.a.body || ""
                color: palette.placeholderText
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
    }

    Item {
        visible: view.a.kind === "notification"
        anchors.fill: parent
        anchors.margins: 14
        anchors.topMargin: 12
        // The buttons take the bottom row.
        anchors.bottomMargin: view.hasButtons ? 48 : 14
        Kirigami.Icon {
            id: appIcon
            anchors.verticalCenter: parent.verticalCenter
            width: 32
            height: 32
            source: view.a.icon || "preferences-desktop-notification-symbolic"
            fallback: "preferences-desktop-notification-symbolic"
        }
        Column {
            anchors.left: appIcon.right
            anchors.leftMargin: 12
            anchors.right: nowText.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text {
                objectName: "alertTitle"
                width: parent.width
                text: view.a.title || ""
                color: palette.windowText
                font.pixelSize: 13
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                visible: text !== ""
                width: parent.width
                text: view.a.body || ""
                color: palette.placeholderText
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
        Text {
            id: nowText
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: 2
            text: "now"
            color: palette.placeholderText
            font.pixelSize: 12
        }
    }

    Row {
        objectName: "notificationButtons"
        visible: view.hasButtons
        anchors.left: parent.left
        anchors.leftMargin: 58
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        spacing: 6
        Repeater {
            model: view.hasButtons ? view.a.buttons : []
            delegate: Rectangle {
                required property var modelData
                required property int index
                objectName: "notificationButton" + index
                width: Math.min(150, label.implicitWidth + 24)
                height: 26
                radius: 13
                color: buttonArea.containsMouse ? Qt.rgba(palette.windowText.r, palette.windowText.g, palette.windowText.b, 0.22) : Qt.rgba(palette.windowText.r, palette.windowText.g, palette.windowText.b, 0.12)
                Text {
                    id: label
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, 126)
                    text: modelData.label
                    color: palette.windowText
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                MouseArea {
                    id: buttonArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: view.buttonClicked(modelData.key)
                }
            }
        }
    }

    Row {
        objectName: "zapfastAlert"
        visible: view.a.kind === "zapfast"
        anchors.fill: parent
        anchors.margins: 14
        anchors.topMargin: 12
        spacing: 10
        Kirigami.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: 28
            height: 28
            source: "mail-message-new"
            fallback: "chat-message-new"
            color: palette.windowText
            isMask: true
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 28 - 10
            spacing: 2
            Text {
                objectName: "zapfastSender"
                width: parent.width
                text: view.a.title || ""
                color: palette.windowText
                font.pixelSize: 13
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                objectName: "zapfastText"
                width: parent.width
                text: view.a.body || ""
                color: palette.placeholderText
                font.pixelSize: 12
                elide: Text.ElideRight
                visible: text !== ""
            }
        }
    }

    Row {
        objectName: "colorAlert"
        visible: view.a.kind === "color"
        anchors.centerIn: parent
        spacing: 9
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            radius: 8
            color: view.a.kind === "color" ? view.a.value : "transparent"
            border.color: Qt.rgba(palette.windowText.r, palette.windowText.g, palette.windowText.b, 0.25)
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: view.a.kind === "color" ? String(view.a.value).toUpperCase() : ""
            color: palette.windowText
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Copied"
            color: palette.placeholderText
            font.pixelSize: 12
        }
    }

    Row {
        objectName: "powerAlert"
        visible: view.a.kind === "power"
        anchors.centerIn: parent
        spacing: 8
        readonly property string level: String(Math.round((view.a.value || 0) / 20) * 20).padStart(3, "0")
        Kirigami.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            source: "battery-" + parent.level + (view.a.plugged ? "-charging" : "")
            color: view.a.plugged ? "#4ade80" : palette.windowText
            isMask: true
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(view.a.value || 0) + "%"
            color: palette.windowText
            font.pixelSize: 13
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: !view.a.plugged ? "On battery" : view.a.value >= 100 ? "Plugged in, full" : "Charging"
            color: palette.placeholderText
            font.pixelSize: 12
        }
    }

    Row {
        objectName: "numLockAlert"
        visible: view.a.kind === "numlock"
        anchors.centerIn: parent
        spacing: 8
        Kirigami.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            source: "input-num-on"
            fallback: "input-keyboard-symbolic"
            color: view.a.on ? "#30d158" : palette.windowText
            isMask: true
        }
        Text {
            objectName: "numLockAlertText"
            anchors.verticalCenter: parent.verticalCenter
            text: view.a.on ? "Num Lock on" : "Num Lock off"
            color: palette.windowText
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
    }

    Row {
        objectName: "capsLockAlert"
        visible: view.a.kind === "capslock"
        anchors.centerIn: parent
        spacing: 8
        Kirigami.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            source: view.a.on ? "caps-on" : "caps-off"
            fallback: "input-keyboard-symbolic"
            color: view.a.on ? "#ff9f0a" : palette.windowText
            isMask: true
        }
        Text {
            objectName: "capsLockAlertText"
            anchors.verticalCenter: parent.verticalCenter
            text: view.a.on ? "Caps Lock on" : "Caps Lock off"
            color: palette.windowText
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
    }

    Row {
        objectName: "privacyAlert"
        visible: view.a.kind === "privacy"
        anchors.centerIn: parent
        spacing: 8
        Kirigami.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            source: view.a.device === "camera" ? "camera-web-symbolic" : "audio-input-microphone-symbolic"
            color: "#ff9f0a"
            isMask: true
        }
        Text {
            objectName: "privacyAlertApp"
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 140)
            text: view.a.app || ""
            color: palette.windowText
            font.pixelSize: 13
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Text {
            objectName: "privacyAlertText"
            anchors.verticalCenter: parent.verticalCenter
            text: view.a.device === "camera" ? "is using the camera" : "is using the microphone"
            color: palette.placeholderText
            font.pixelSize: 12
        }
    }

    Item {
        visible: view.a.kind === "device"
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.topMargin: 6
        readonly property bool on: !!view.a.connected

        Rectangle {
            id: deviceCircle
            anchors.verticalCenter: parent.verticalCenter
            width: 44
            height: 44
            radius: 22
            color: parent.on ? "#0b2a52" : palette.base
            border.color: parent.on ? "#2a5c99" : palette.button
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 20
                height: 20
                source: (view.a.icon || "preferences-system-bluetooth") + "-symbolic"
                fallback: "preferences-system-bluetooth"
                color: deviceCircle.parent.on ? "#5aa9ff" : palette.mid
                isMask: true
            }
        }
        Column {
            anchors.left: deviceCircle.right
            anchors.leftMargin: 12
            anchors.right: badge.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Text {
                objectName: "deviceName"
                width: parent.width
                text: view.a.name || ""
                color: deviceCircle.parent.on ? palette.windowText : palette.placeholderText
                font.pixelSize: 14
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Rectangle {
                readonly property bool low: view.a.battery >= 0 && view.a.battery <= 15
                visible: view.a.battery >= 0
                width: chipRow.implicitWidth + 16
                height: 22
                radius: 11
                color: palette.base
                Row {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 6
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16
                        height: 8
                        radius: 2
                        color: "transparent"
                        border.color: chipRow.parent.low ? "#ff6b6b" : palette.mid
                        Rectangle {
                            x: 1.5
                            y: 1.5
                            width: Math.max(1, (parent.width - 3) * Math.max(0, view.a.battery) / 100)
                            height: parent.height - 3
                            radius: 1
                            color: chipRow.parent.low ? "#ff6b6b" : palette.windowText
                        }
                    }
                    Text {
                        objectName: "deviceBattery"
                        anchors.verticalCenter: parent.verticalCenter
                        text: view.a.battery + "%"
                        color: chipRow.parent.low ? "#ff8a8a" : palette.windowText
                        font.pixelSize: 12
                        font.features: { "tnum": 1 }
                    }
                }
            }
        }
        Rectangle {
            id: badge
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            height: 22
            radius: 11
            color: parent.on ? "#30d158" : palette.button
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 12
                height: 12
                source: badge.parent.on ? "checkmark-symbolic" : "window-close-symbolic"
                color: badge.parent.on ? "#000000" : palette.placeholderText
                isMask: true
            }
        }
    }

    // ── Network Security & Intrusion Detection Alert ────────────────
    Item {
        visible: view.a.kind === "security"
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16

        Rectangle {
            id: secCircle
            anchors.verticalCenter: parent.verticalCenter
            width: 44
            height: 44
            radius: 22
            color: view.a.severity === "critical" ? "#4c0519" : "#451a03"
            border.color: view.a.severity === "critical" ? "#e11d48" : "#d97706"
            border.width: 1.5

            Kirigami.Icon {
                anchors.centerIn: parent
                width: 22
                height: 22
                source: "security-high-symbolic"
                color: view.a.severity === "critical" ? "#fb7185" : "#fbbf24"
                isMask: true
            }
        }

        Column {
            anchors.left: secCircle.right
            anchors.leftMargin: 12
            anchors.right: secActionBtn.visible ? secActionBtn.left : parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Row {
                spacing: 6
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6
                    height: 6
                    radius: 3
                    color: view.a.severity === "critical" ? "#e11d48" : "#d97706"
                }
                Text {
                    text: view.a.title || "Intrusion Alert"
                    color: palette.windowText
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
            }

            Text {
                width: parent.width
                text: view.a.details || ""
                color: view.a.severity === "critical" ? "#fca5a5" : "#fde68a"
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }

        Rectangle {
            id: secActionBtn
            visible: !!view.a.mac && view.a.mac.length > 5
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 58
            height: 26
            radius: 8
            color: "#e11d48"

            Text {
                anchors.centerIn: parent
                text: "Block"
                color: "#ffffff"
                font.pixelSize: 11
                font.weight: Font.Bold
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    view.buttonClicked("block")
                }
            }
        }
    }

    // ── Network Device Connection Alert ─────────────────────────────
    Item {
        visible: view.a.kind === "network_device"
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16

        Rectangle {
            id: netDevCircle
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            height: 40
            radius: 20
            color: view.a.connected ? "#064e3b" : palette.button
            border.color: view.a.connected ? "#10b981" : palette.mid
            border.width: 1

            Kirigami.Icon {
                anchors.centerIn: parent
                width: 20
                height: 20
                source: "network-wireless-symbolic"
                color: netDevCircle.parent.connected ? "#34d399" : palette.placeholderText
                isMask: true
            }
        }

        Column {
            anchors.left: netDevCircle.right
            anchors.leftMargin: 12
            anchors.right: netDevBadge.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                text: view.a.name || "Client Device"
                color: palette.windowText
                font.pixelSize: 13
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Row {
                spacing: 6
                Text {
                    text: (view.a.vendor ? view.a.vendor + " · " : "") + (view.a.ip || "")
                    color: palette.placeholderText
                    font.pixelSize: 11
                    font.features: { "tnum": 1 }
                }
            }
        }

        Rectangle {
            id: netDevBadge
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            height: 22
            radius: 11
            color: view.a.connected ? "#10b981" : palette.button
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 12
                height: 12
                source: netDevBadge.parent.connected ? "checkmark-symbolic" : "window-close-symbolic"
                color: netDevBadge.parent.connected ? "#000000" : palette.placeholderText
                isMask: true
            }
        }
    }

    // ── Privacy Mode Toggle Alert ───────────────────────────────────
    Row {
        visible: view.a.kind === "privacy_mode"
        anchors.centerIn: parent
        spacing: 12

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 32
            height: 32
            radius: 16
            color: view.a.enabled ? "#064e3b" : palette.button
            border.color: view.a.enabled ? "#10b981" : "transparent"
            border.width: 1

            Kirigami.Icon {
                anchors.centerIn: parent
                width: 16
                height: 16
                source: "security-high-symbolic"
                color: view.a.enabled ? "#34d399" : palette.placeholderText
                isMask: true
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                text: view.a.title || "Privacy Mode"
                color: palette.windowText
                font.pixelSize: 13
                font.weight: Font.Bold
            }

            Text {
                text: view.a.details || ""
                color: view.a.enabled ? "#6ee7b7" : palette.placeholderText
                font.pixelSize: 11
            }
        }
    }
}
