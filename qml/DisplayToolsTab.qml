import QtQuick
import QtQuick.Controls
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami
import Island

Item {
    id: displayTab
    implicitWidth: 600
    implicitHeight: 390

    readonly property var disp: DisplayControl

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        // Top Row: Brightness & Night Light Controls
        Row {
            width: parent.width
            spacing: 12

            // Brightness Card
            Rectangle {
                width: (parent.width - 12) / 2
                height: 140
                radius: 12
                color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
                border.color: Qt.rgba(1, 1, 1, 0.1)

                Column {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    Row {
                        spacing: 8
                        Kirigami.Icon {
                            width: 18
                            height: 18
                            source: "brightness-high"
                            color: "#f59e0b"
                        }
                        Text {
                            text: "Display Brightness"
                            color: palette.windowText
                            font.weight: Font.DemiBold
                            font.pixelSize: 13
                        }
                        Item { width: 4 }
                        Text {
                            anchors.right: parent.right
                            text: disp.brightness + "%"
                            color: "#f59e0b"
                            font.bold: true
                            font.pixelSize: 13
                        }
                    }

                    QQC.Slider {
                        width: parent.width
                        from: 5
                        to: 100
                        value: disp.brightness
                        onMoved: disp.setBrightness(Math.round(value))
                        onValueChanged: {
                            if (pressed) {
                                disp.setBrightness(Math.round(value))
                            }
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: 8
                        Repeater {
                            model: [25, 50, 75, 100]
                            Button {
                                text: modelData + "%"
                                width: (parent.width - 24) / 4
                                height: 26
                                onClicked: disp.setBrightness(modelData)
                            }
                        }
                    }
                }
            }

            // Night Light & Warmth Card
            Rectangle {
                width: (parent.width - 12) / 2
                height: 140
                radius: 12
                color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
                border.color: Qt.rgba(1, 1, 1, 0.1)

                Column {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    Row {
                        width: parent.width
                        spacing: 8
                        Kirigami.Icon {
                            width: 18
                            height: 18
                            source: "weather-clear-night"
                            color: disp.nightLightRunning ? "#f97316" : palette.placeholderText
                        }
                        Text {
                            text: "Night Light (Blue Light)"
                            color: palette.windowText
                            font.weight: Font.DemiBold
                            font.pixelSize: 13
                        }
                        Item { width: 4 }
                        Rectangle {
                            anchors.right: parent.right
                            width: 50
                            height: 22
                            radius: 11
                            color: disp.nightLightRunning ? "#f97316" : Qt.rgba(1, 1, 1, 0.1)
                            Text {
                                anchors.centerIn: parent
                                text: disp.nightLightRunning ? "ON" : "OFF"
                                color: disp.nightLightRunning ? "#ffffff" : palette.placeholderText
                                font.pixelSize: 10
                                font.weight: Font.Bold
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: disp.toggleNightLight()
                            }
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: 8
                        Text { text: "Warmth"; color: palette.placeholderText; font.pixelSize: 11 }
                        Text {
                            anchors.right: parent.right
                            text: disp.nightLightTemperature + "K"
                            color: palette.windowText
                            font.pixelSize: 11
                        }
                    }

                    QQC.Slider {
                        width: parent.width
                        from: 2500
                        to: 6500
                        stepSize: 100
                        value: disp.nightLightTemperature
                        onMoved: disp.setNightLightTemperature(Math.round(value))
                        onValueChanged: {
                            if (pressed) {
                                disp.setNightLightTemperature(Math.round(value))
                            }
                        }
                    }
                }
            }
        }

        // Screen Capture & Creative Tools
        Rectangle {
            width: parent.width
            height: 180
            radius: 12
            color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
            border.color: Qt.rgba(1, 1, 1, 0.1)

            Column {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 14

                Row {
                    spacing: 8
                    Kirigami.Icon {
                        width: 18
                        height: 18
                        source: "spectacle"
                        color: "#ec4899"
                    }
                    Text {
                        text: "KDE Spectacle Capture & Eyedropper"
                        color: palette.windowText
                        font.weight: Font.DemiBold
                        font.pixelSize: 13
                    }
                }

                Row {
                    width: parent.width
                    spacing: 12

                    // Area Screenshot
                    Button {
                        width: (parent.width - 48) / 5
                        height: 70
                        Column {
                            anchors.centerIn: parent
                            spacing: 6
                            Kirigami.Icon { width: 22; height: 22; source: "select-rectangular"; anchors.horizontalCenter: parent.horizontalCenter }
                            Text { text: "Area"; color: palette.windowText; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
                        }
                        onClicked: disp.captureArea()
                    }

                    // Window Screenshot
                    Button {
                        width: (parent.width - 48) / 5
                        height: 70
                        Column {
                            anchors.centerIn: parent
                            spacing: 6
                            Kirigami.Icon { width: 22; height: 22; source: "window"; anchors.horizontalCenter: parent.horizontalCenter }
                            Text { text: "Window"; color: palette.windowText; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
                        }
                        onClicked: disp.captureWindow()
                    }

                    // Fullscreen Screenshot
                    Button {
                        width: (parent.width - 48) / 5
                        height: 70
                        Column {
                            anchors.centerIn: parent
                            spacing: 6
                            Kirigami.Icon { width: 22; height: 22; source: "view-fullscreen"; anchors.horizontalCenter: parent.horizontalCenter }
                            Text { text: "Full Screen"; color: palette.windowText; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
                        }
                        onClicked: disp.captureFullscreen()
                    }

                    // Screen Record
                    Button {
                        width: (parent.width - 48) / 5
                        height: 70
                        Column {
                            anchors.centerIn: parent
                            spacing: 6
                            Kirigami.Icon { width: 22; height: 22; source: "media-record"; color: "#ef4444"; anchors.horizontalCenter: parent.horizontalCenter }
                            Text { text: "Record"; color: palette.windowText; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
                        }
                        onClicked: disp.recordScreen()
                    }

                    // Precision Color Picker
                    Button {
                        width: (parent.width - 48) / 5
                        height: 70
                        Column {
                            anchors.centerIn: parent
                            spacing: 6
                            Kirigami.Icon { width: 22; height: 22; source: "color-picker"; color: "#a855f7"; anchors.horizontalCenter: parent.horizontalCenter }
                            Text { text: "Eyedropper"; color: palette.windowText; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
                        }
                        onClicked: disp.pickColor()
                    }
                }
            }
        }
    }
}
