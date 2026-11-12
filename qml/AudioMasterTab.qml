import QtQuick
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami
import Island

Item {
    id: audioTab
    implicitWidth: 600
    implicitHeight: 390

    readonly property var audio: AudioMaster

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        // Sinks & Microphone Row
        Row {
            width: parent.width
            spacing: 12

            // Output Sinks Selector
            Rectangle {
                width: (parent.width - 12) * 0.58
                height: 140
                radius: 12
                color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
                border.color: Qt.rgba(1, 1, 1, 0.1)

                Column {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    Row {
                        spacing: 6
                        Kirigami.Icon {
                            width: 15
                            height: 15
                            source: "audio-speakers"
                            color: "#38bdf8"
                        }
                        Text {
                            text: "Audio Output Sink"
                            color: palette.windowText
                            font.weight: Font.DemiBold
                            font.pixelSize: 12
                        }
                    }

                    ListView {
                        width: parent.width
                        height: 90
                        clip: true
                        spacing: 4
                        model: audio.sinks
                        delegate: Rectangle {
                            width: parent.width
                            height: 28
                            radius: 6
                            readonly property bool isDefault: modelData.isDefault
                            color: isDefault ? Qt.rgba(0.22, 0.74, 0.97, 0.25) : (mouseArea.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent")
                            border.color: isDefault ? "#38bdf8" : "transparent"

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8

                                Kirigami.Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 14
                                    height: 14
                                    source: modelData.icon || "audio-speakers"
                                    color: isDefault ? "#38bdf8" : palette.placeholderText
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 60
                                    elide: Text.ElideRight
                                    text: modelData.description || modelData.name
                                    color: isDefault ? "#38bdf8" : palette.windowText
                                    font.pixelSize: 11
                                    font.weight: isDefault ? Font.DemiBold : Font.Normal
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: isDefault
                                    text: modelData.volume + "%"
                                    color: palette.placeholderText
                                    font.pixelSize: 10
                                }
                            }

                            MouseArea {
                                id: mouseArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: audio.setDefaultSink(modelData.name)
                            }
                        }
                    }
                }
            }

            // Microphone Input & Live Gain Card
            Rectangle {
                width: (parent.width - 12) * 0.42
                height: 140
                radius: 12
                color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
                border.color: Qt.rgba(1, 1, 1, 0.1)

                Column {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    Row {
                        width: parent.width
                        spacing: 6
                        Kirigami.Icon {
                            width: 15
                            height: 15
                            source: audio.sourceMuted ? "audio-input-microphone-muted" : "audio-input-microphone"
                            color: audio.sourceMuted ? "#ef4444" : "#10b981"
                        }
                        Text {
                            text: "Microphone"
                            color: palette.windowText
                            font.weight: Font.DemiBold
                            font.pixelSize: 12
                        }
                        Item { Layout.fillWidth: true; width: 10 }
                        Rectangle {
                            anchors.right: parent.right
                            width: 50
                            height: 20
                            radius: 4
                            color: audio.sourceMuted ? "#ef4444" : Qt.rgba(1, 1, 1, 0.1)
                            Text {
                                anchors.centerIn: parent
                                text: audio.sourceMuted ? "MUTED" : "LIVE"
                                color: audio.sourceMuted ? "#ffffff" : "#10b981"
                                font.pixelSize: 9
                                font.weight: Font.Bold
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: audio.toggleSourceMute()
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: audio.defaultSource.length > 0 ? audio.defaultSource : "Default Input"
                        color: palette.placeholderText
                        font.pixelSize: 10
                    }

                    // Live mic input level meter
                    Row {
                        width: parent.width
                        spacing: 8
                        Text { text: "Level"; color: palette.placeholderText; font.pixelSize: 10 }
                        Rectangle {
                            width: parent.width - 40
                            height: 8
                            radius: 4
                            color: Qt.rgba(1, 1, 1, 0.1)
                            Rectangle {
                                width: parent.width * audio.micLevel
                                height: parent.height
                                radius: 4
                                color: audio.micLevel > 0.8 ? "#ef4444" : (audio.micLevel > 0.5 ? "#f59e0b" : "#10b981")
                            }
                        }
                    }

                    // Mic Volume Slider
                    Row {
                        width: parent.width
                        spacing: 6
                        QQC.Slider {
                            width: parent.width - 32
                            from: 0
                            to: 100
                            value: audio.sourceVolume
                            onMoved: audio.setSourceVolume(Math.round(value))
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: audio.sourceVolume + "%"
                            color: palette.windowText
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }

        // Per-App Volume Mixer
        Rectangle {
            width: parent.width
            height: 200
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
                        source: "view-media-equalizer"
                        color: "#f59e0b"
                    }
                    Text {
                        text: "Per-Application Audio Streams"
                        color: palette.windowText
                        font.weight: Font.DemiBold
                        font.pixelSize: 12
                    }
                }

                ListView {
                    width: parent.width
                    height: 154
                    clip: true
                    spacing: 6
                    model: audio.appStreams
                    delegate: Row {
                        width: parent.width
                        spacing: 10

                        Kirigami.Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 20
                            height: 20
                            source: modelData.iconName || "applications-multimedia"
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 140
                            elide: Text.ElideRight
                            text: modelData.appName
                            color: palette.windowText
                            font.pixelSize: 12
                        }

                        QQC.Slider {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 240
                            from: 0
                            to: 120
                            value: modelData.volume
                            onMoved: audio.setAppVolume(modelData.id, Math.round(value))
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 32
                            text: modelData.volume + "%"
                            color: palette.placeholderText
                            font.pixelSize: 11
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24
                            height: 24
                            radius: 4
                            color: modelData.muted ? "#ef4444" : Qt.rgba(1, 1, 1, 0.1)
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: 14
                                height: 14
                                source: modelData.muted ? "audio-volume-muted" : "audio-volume-high"
                                color: modelData.muted ? "#ffffff" : palette.windowText
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: audio.toggleAppMute(modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
