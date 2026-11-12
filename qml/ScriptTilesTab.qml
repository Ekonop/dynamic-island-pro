import QtQuick
import QtQuick.Controls
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami
import Island

Item {
    id: scriptTilesTab
    implicitWidth: 600
    implicitHeight: 390

    readonly property var scripts: CustomScripts
    property bool showCreator: false

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        // Header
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
                text: "Script Tiles & Live Automation"
                color: palette.windowText
                font.weight: Font.DemiBold
                font.pixelSize: 13
            }
            Item {
                width: Math.max(0, parent.width - 18 - 200 - btnRow.implicitWidth - 20)
            }
            Row {
                id: btnRow
                anchors.right: parent.right
                spacing: 6
                Button {
                    text: showCreator ? "Close Creator" : "+ New Script Tile"
                    icon.name: showCreator ? "dialog-cancel" : "document-new"
                    onClicked: showCreator = !showCreator
                }
                Button {
                    text: "Scripts Folder"
                    icon.name: "folder-open"
                    onClicked: scripts.openScriptsFolder()
                }
                Button {
                    icon.name: "view-refresh"
                    onClicked: scripts.refresh()
                }
            }
        }

        // Script Creator Panel (Slide Down)
        Rectangle {
            width: parent.width
            height: showCreator ? 130 : 0
            visible: height > 0
            radius: 10
            clip: true
            color: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.7)
            border.color: Qt.rgba(1, 1, 1, 0.15)
            Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

            Column {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                Row {
                    width: parent.width
                    spacing: 8
                    TextField {
                        id: scriptNameField
                        width: 160
                        placeholderText: "script_name.sh"
                    }
                    TextField {
                        id: scriptTitleField
                        width: 130
                        placeholderText: "Tile Title"
                    }
                    TextField {
                        id: scriptIconField
                        width: 110
                        text: "utilities-terminal"
                        placeholderText: "Icon"
                    }
                    ComboBox {
                        id: scriptColorCombo
                        width: 110
                        model: ["#38bdf8", "#10b981", "#f59e0b", "#a855f7", "#ec4899", "#ef4444"]
                        delegate: ItemDelegate {
                            width: parent.width
                            contentItem: Row {
                                spacing: 6
                                Rectangle { width: 14; height: 14; radius: 7; color: modelData; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: modelData; color: palette.windowText; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 11 }
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: 8
                    TextField {
                        id: scriptCmdField
                        width: parent.width - 100
                        placeholderText: "Command that prints value (e.g., uptime -p, df -h / | awk 'NR==2 {print $4}')"
                    }
                    Button {
                        text: "Create"
                        icon.name: "dialog-ok-apply"
                        highlighted: true
                        onClicked: {
                            let name = scriptNameField.text.trim()
                            if (!name.endsWith(".sh")) name += ".sh"
                            let title = scriptTitleField.text.trim() || name
                            let icon = scriptIconField.text.trim() || "utilities-terminal"
                            let color = scriptColorCombo.currentValue || "#38bdf8"
                            let cmd = scriptCmdField.text.trim() || "echo Ready"

                            let content = "#!/usr/bin/env bash\n" +
                                          "VAL=$(" + cmd + " 2>/dev/null || echo N/A)\n" +
                                          "echo '{\"title\":\"" + title + "\",\"value\":\"'\"$VAL\"'\",\"icon\":\"" + icon + "\",\"color\":\"" + color + "\"}'\n"

                            if (scripts.createCustomScript(name, content)) {
                                scriptNameField.text = ""
                                scriptTitleField.text = ""
                                scriptCmdField.text = ""
                                showCreator = false
                            }
                        }
                    }
                }
            }
        }

        // Tiles Grid
        GridView {
            width: parent.width
            height: showCreator ? 200 : 330
            clip: true
            cellWidth: (parent.width - 10) / 2
            cellHeight: 76
            model: scripts.tiles
            delegate: Rectangle {
                id: tileRect
                width: (scriptTilesTab.width - 38) / 2
                height: 66
                radius: 10
                color: tileMouse.containsMouse ? Qt.rgba(palette.button.r, palette.button.g, palette.button.b, 0.8) : Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.6)
                border.color: tileMouse.containsMouse ? (modelData.color || palette.accent) : Qt.rgba(1, 1, 1, 0.1)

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
                        width: parent.width - 76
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

                    // Delete button for user custom script tiles
                    Kirigami.Icon {
                        visible: tileMouse.containsMouse && !!modelData.file
                        width: 14
                        height: 14
                        anchors.verticalCenter: parent.verticalCenter
                        source: "edit-delete"
                        color: palette.placeholderText
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (modelData.file) {
                                    scripts.deleteCustomScript(modelData.file)
                                }
                            }
                        }
                    }
                }

                MouseArea {
                    id: tileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (modelData.action) {
                            scripts.runTileAction(modelData.action)
                        } else {
                            scripts.refresh()
                        }
                    }
                }
            }
        }
    }
}
