import QtQuick
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami
import Island

Item {
    id: calcTab
    implicitWidth: 600
    implicitHeight: 390

    readonly property var calc: SpotCalc

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        // Input Field Card
        Rectangle {
            width: parent.width
            height: 110
            radius: 12
            color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
            border.color: calc.isValid ? "#38bdf8" : Qt.rgba(1, 1, 1, 0.1)

            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                Row {
                    width: parent.width
                    spacing: 8
                    Kirigami.Icon {
                        width: 16
                        height: 16
                        source: "accessories-calculator"
                        color: "#38bdf8"
                    }
                    Text {
                        text: "Spot Calculator & Unit Converter"
                        color: palette.windowText
                        font.weight: Font.DemiBold
                        font.pixelSize: 12
                    }
                    Item { Layout.fillWidth: true; width: 10 }
                    Text {
                        anchors.right: parent.right
                        text: "e.g. 1024 * 768, 0x2A, 50 km in miles, 42 in bin"
                        color: palette.placeholderText
                        font.pixelSize: 10
                    }
                }

                QQC.TextField {
                    id: inputField
                    width: parent.width
                    placeholderText: "Type expression or conversion..."
                    text: calc.input
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    focus: true
                    onTextChanged: calc.input = text
                }

                Row {
                    width: parent.width
                    visible: calc.isValid
                    spacing: 8
                    Text {
                        text: calc.result
                        color: "#38bdf8"
                        font.pixelSize: 20
                        font.weight: Font.Bold
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: calc.subtext
                        color: palette.placeholderText
                        font.pixelSize: 12
                    }
                }
            }
        }

        // History Card
        Rectangle {
            width: parent.width
            height: 230
            radius: 12
            color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
            border.color: Qt.rgba(1, 1, 1, 0.1)

            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                Row {
                    width: parent.width
                    spacing: 8
                    Kirigami.Icon {
                        width: 14
                        height: 14
                        source: "view-history"
                        color: palette.placeholderText
                    }
                    Text {
                        text: "Recent Calculations"
                        color: palette.windowText
                        font.weight: Font.DemiBold
                        font.pixelSize: 12
                    }
                    Item { Layout.fillWidth: true; width: 10 }
                    Text {
                        anchors.right: parent.right
                        text: "Clear"
                        color: "#ef4444"
                        font.pixelSize: 11
                        MouseArea {
                            anchors.fill: parent
                            onClicked: calc.clearHistory()
                        }
                    }
                }

                ListView {
                    width: parent.width
                    height: 180
                    clip: true
                    spacing: 6
                    model: calc.history
                    delegate: Rectangle {
                        width: parent.width
                        height: 32
                        radius: 6
                        color: itemArea.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 12

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.expr
                                color: palette.windowText
                                font.pixelSize: 12
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "="
                                color: palette.placeholderText
                                font.pixelSize: 12
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.result
                                color: "#38bdf8"
                                font.weight: Font.DemiBold
                                font.pixelSize: 13
                            }
                        }

                        MouseArea {
                            id: itemArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: inputField.text = modelData.result
                        }
                    }
                }
            }
        }
    }
}
