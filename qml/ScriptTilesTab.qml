import QtQuick
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami
import Island

Item {
    id: scriptTilesTab
    implicitWidth: 600
    implicitHeight: 390

    readonly property var scripts: CustomScripts

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        Row {
            width: parent.width
            spacing: 8
            Kirigami.Icon {
                width: 18
                height: 18
                source: "utilities-terminal"
                color: "#a855f7"
            }
            Text {
                text: "Extensible Custom Script Tiles"
                color: palette.windowText
                font.weight: Font.DemiBold
                font.pixelSize: 13
            }
            Item { Layout.fillWidth: true; width: 10 }
            Button {
                anchors.right: parent.right
                text: "Open Scripts Folder"
                icon.name: "folder-open"
                onClicked: scripts.openScriptsFolder()
            }
        }

        Text {
            width: parent.width
            text: "Drop any executable bash/python script into the scripts folder. If it outputs JSON: {\"title\":\"...\",\"value\":\"...\",\"icon\":\"...\",\"color\":\"...\"}, it will automatically turn into a live dynamic tile here."
            color: palette.placeholderText
            font.pixelSize: 11
            wrapMode: Text.WordWrap
        }

        GridView {
            width: parent.width
            height: 270
            clip: true
            cellWidth: (parent.width - 10) / 2
            cellHeight: 76
            model: scripts.tiles
            delegate: Rectangle {
                width: (scriptTilesTab.width - 38) / 2
                height: 66
                radius: 10
                color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
                border.color: Qt.rgba(1, 1, 1, 0.1)

                Row {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 10

                    Rectangle {
                        width: 36
                        height: 36
                        radius: 8
                        color: Qt.rgba(1, 1, 1, 0.08)
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            source: modelData.icon || "utilities-terminal"
                            color: modelData.color || "#a855f7"
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 56
                        spacing: 3

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: modelData.title
                            color: palette.windowText
                            font.weight: Font.DemiBold
                            font.pixelSize: 12
                        }

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: modelData.value
                            color: modelData.color || palette.placeholderText
                            font.pixelSize: 11
                        }
                    }
                }
            }
        }
    }
}
