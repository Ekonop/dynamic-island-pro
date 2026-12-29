import QtQuick
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami

// Dedicated SSH Sessions section, at the same level as the Dev Dashboard.
// In Dynamic Island Pro, SshdWatcher runs in EmbeddedNoTray mode (no tray icon here).
Item {
    id: sshTab
    implicitWidth: 640
    implicitHeight: 420

    property var watcher: null

    readonly property color cardBg: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.55)
    readonly property color cardBorder: Qt.rgba(palette.windowText.r, palette.windowText.g, palette.windowText.b, 0.10)
    readonly property color dimText: palette.placeholderText
    readonly property color activeColor: "#22c55e"
    readonly property color failedColor: "#f59e0b"

    Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        // Header
        Row {
            id: headerRow
            width: parent.width
            spacing: 10

            Rectangle {
                width: 32
                height: 32
                radius: 10
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#22c55e" }
                    GradientStop { position: 1.0; color: "#06b6d4" }
                }
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 17
                    height: 17
                    source: "network-server"
                    color: "#ffffff"
                    isMask: true
                }
            }

            Column {
                id: titleColumn
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Text {
                    text: "SSH Sessions"
                    color: palette.windowText
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
                Text {
                    text: (sshTab.watcher ? sshTab.watcher.summary : "")
                    color: sshTab.dimText
                    font.pixelSize: 10
                }
            }

            Item { width: Math.max(0, headerRow.width - 32 - 10 - titleColumn.implicitWidth - 10 - refreshPill.width); height: 1 }

            Pill {
                id: refreshPill
                height: 26
                primary: true
                iconName: "view-refresh"
                text: "Refresh"
                onClicked: if (sshTab.watcher) sshTab.watcher.refresh()
            }
        }

        // Summary strip
        Row {
            id: kpiRow
            width: parent.width
            spacing: 8

            Repeater {
                model: [
                    { label: "ACTIVE NOW", value: String((sshTab.watcher ? sshTab.watcher.activeCount : 0)), accent: "#22c55e", icon: "network-connect" },
                    { label: "SSHD", value: (sshTab.watcher && sshTab.watcher.sshdRunning) ? "listening :22" : "not listening", accent: (sshTab.watcher && sshTab.watcher.sshdRunning) ? "#22c55e" : "#f59e0b", icon: "network-server" },
                    { label: "FAILED · 24H", value: String((sshTab.watcher ? sshTab.watcher.failed24h : 0)), accent: "#f59e0b", icon: "dialog-warning" },
                    { label: "IDENTITIES · 7D", value: String((sshTab.watcher ? sshTab.watcher.recentAgents : []).length), accent: "#38bdf8", icon: "user-identity" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    width: (kpiRow.width - 3 * kpiRow.spacing) / 4
                    height: 54
                    radius: 10
                    color: sshTab.cardBg
                    border.color: sshTab.cardBorder
                    border.width: 1

                    Column {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 2
                        Row {
                            spacing: 4
                            Kirigami.Icon {
                                width: 11
                                height: 11
                                source: modelData.icon
                                color: modelData.accent
                                isMask: true
                            }
                            Text {
                                text: modelData.label
                                color: sshTab.dimText
                                font.pixelSize: 8
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.6
                            }
                        }
                        Text {
                            text: modelData.value
                            color: palette.windowText
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            font.features: { "tnum": 1 }
                        }
                    }
                }
            }
        }

        // Active + grouped history + raw session log
        Row {
            id: contentRow
            width: parent.width
            height: parent.height - headerRow.height - kpiRow.height - 2 * parent.spacing
            spacing: 10

            Rectangle {
                id: activePanel
                width: (contentRow.width - 2 * contentRow.spacing) * 0.36
                height: contentRow.height
                radius: 12
                color: sshTab.cardBg
                border.color: sshTab.cardBorder
                border.width: 1

                Column {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 7
                    Row {
                        width: parent.width
                        spacing: 6
                        Kirigami.Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 14; height: 14
                            source: "network-connect"
                            color: sshTab.activeColor
                            isMask: true
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Active now"
                            color: palette.windowText
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: (sshTab.watcher ? sshTab.watcher.activeCount : 0)
                            color: sshTab.dimText
                            font.pixelSize: 10
                        }
                    }
                    ListView {
                        id: activeList
                        width: parent.width
                        height: parent.height - 26
                        clip: true
                        spacing: 2
                        model: (sshTab.watcher ? sshTab.watcher.activeSessions : [])
                        QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                        delegate: Item {
                            required property var modelData
                            width: ListView.view.width
                            height: 40
                            Rectangle {
                                x: 2; y: 6; width: 8; height: 8; radius: 4
                                color: sshTab.activeColor
                            }
                            Column {
                                anchors.left: parent.left
                                anchors.leftMargin: 17
                                anchors.right: activeDuration.left
                                anchors.rightMargin: 8
                                Text {
                                    width: parent.width
                                    text: modelData.label + (modelData.listStatus === "whitelist" ? " ✓" : modelData.listStatus === "blacklist" ? " ⛔" : "")
                                    color: modelData.listStatus === "blacklist" ? sshTab.failedColor : palette.windowText
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: parent.width
                                    text: modelData.detail
                                    color: sshTab.dimText
                                    font.pixelSize: 9
                                    font.family: "monospace"
                                    elide: Text.ElideRight
                                }
                            }
                            Column {
                                id: activeDuration
                                anchors.right: parent.right
                                anchors.rightMargin: 2
                                Text {
                                    anchors.right: parent.right
                                    text: modelData.durationText
                                    color: sshTab.activeColor
                                    font.pixelSize: 11
                                    font.family: "monospace"
                                }
                                Text {
                                    anchors.right: parent.right
                                    text: "since " + modelData.startedText
                                    color: sshTab.dimText
                                    font.pixelSize: 8
                                }
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: activeList.count === 0
                            text: "Nobody is logged in over SSH"
                            color: sshTab.dimText
                            font.pixelSize: 11
                        }
                    }
                }
            }

            Rectangle {
                id: historyPanel
                width: (contentRow.width - 2 * contentRow.spacing) * 0.32
                height: contentRow.height
                radius: 12
                color: sshTab.cardBg
                border.color: sshTab.cardBorder
                border.width: 1

                Column {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 7
                    Row {
                        width: parent.width
                        spacing: 6
                        Kirigami.Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 14; height: 14
                            source: "view-history"
                            color: "#38bdf8"
                            isMask: true
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Recent history"
                            color: palette.windowText
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "7 days"
                            color: sshTab.dimText
                            font.pixelSize: 9
                        }
                    }
                    ListView {
                        id: historyList
                        width: parent.width
                        height: parent.height - 26
                        clip: true
                        spacing: 2
                        model: (sshTab.watcher ? sshTab.watcher.recentAgents : [])
                        QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                        delegate: Item {
                            required property var modelData
                            width: ListView.view.width
                            height: 40
                            Rectangle {
                                x: 2; y: 6; width: 8; height: 8; radius: 4
                                color: modelData.status === "active" ? sshTab.activeColor
                                     : modelData.status === "failed" ? sshTab.failedColor
                                                                     : sshTab.dimText
                            }
                            Column {
                                anchors.left: parent.left
                                anchors.leftMargin: 17
                                anchors.right: historyWhen.left
                                anchors.rightMargin: 8
                                Row {
                                    spacing: 6
                                    Text {
                                        text: modelData.label
                                        color: palette.windowText
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.count === 1 ? "1 session" : modelData.count + " sessions"
                                        color: sshTab.dimText
                                        font.pixelSize: 9
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: modelData.listStatus !== "none"
                                        text: modelData.listStatus === "whitelist" ? "✓ trusted" : "⛔ blacklisted"
                                        color: modelData.listStatus === "whitelist" ? sshTab.activeColor : sshTab.failedColor
                                        font.pixelSize: 9
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: modelData.failedCount > 0
                                        text: modelData.failedCount + " failed"
                                        color: sshTab.failedColor
                                        font.pixelSize: 9
                                    }
                                }
                                Text {
                                    width: parent.width
                                    text: modelData.detail
                                    color: sshTab.dimText
                                    font.pixelSize: 9
                                    font.family: "monospace"
                                    elide: Text.ElideRight
                                }
                            }
                            Text {
                                id: historyWhen
                                anchors.right: parent.right
                                anchors.rightMargin: 2
                                y: 2
                                text: modelData.lastRelative
                                color: sshTab.dimText
                                font.pixelSize: 9
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: historyList.count === 0
                            text: "No SSH logins in the last 7 days"
                            color: sshTab.dimText
                            font.pixelSize: 11
                        }
                    }
                }
            }

            Rectangle {
                id: logPanel
                width: contentRow.width - activePanel.width - historyPanel.width - 2 * contentRow.spacing
                height: contentRow.height
                radius: 12
                color: sshTab.cardBg
                border.color: sshTab.cardBorder
                border.width: 1

                Column {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 7
                    Row {
                        width: parent.width
                        spacing: 6
                        Kirigami.Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 14; height: 14
                            source: "utilities-terminal"
                            color: "#a78bfa"
                            isMask: true
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Session log"
                            color: palette.windowText
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }
                    ListView {
                        id: logList
                        width: parent.width
                        height: parent.height - 26
                        clip: true
                        spacing: 2
                        model: (sshTab.watcher ? sshTab.watcher.recentSessions : [])
                        QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                        delegate: Item {
                            required property var modelData
                            width: ListView.view.width
                            height: 36
                            Rectangle {
                                x: 2; y: 5; width: 7; height: 7; radius: 3.5
                                color: modelData.status === "active" ? sshTab.activeColor
                                     : modelData.status === "failed" ? sshTab.failedColor
                                                                     : sshTab.dimText
                            }
                            Column {
                                anchors.left: parent.left
                                anchors.leftMargin: 16
                                anchors.right: logWhen.left
                                anchors.rightMargin: 8
                                Text {
                                    width: parent.width
                                    text: modelData.label + (modelData.listStatus === "whitelist" ? " ✓" : modelData.listStatus === "blacklist" ? " ⛔" : "") + " · " + modelData.status
                                    color: palette.windowText
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: parent.width
                                    text: modelData.detail
                                    color: sshTab.dimText
                                    font.pixelSize: 8
                                    font.family: "monospace"
                                    elide: Text.ElideRight
                                }
                            }
                            Column {
                                id: logWhen
                                anchors.right: parent.right
                                anchors.rightMargin: 2
                                Text {
                                    anchors.right: parent.right
                                    text: modelData.startedText
                                    color: sshTab.dimText
                                    font.pixelSize: 9
                                    font.family: "monospace"
                                }
                                Text {
                                    anchors.right: parent.right
                                    text: modelData.durationText
                                    color: sshTab.dimText
                                    font.pixelSize: 8
                                    font.family: "monospace"
                                }
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: logList.count === 0
                            text: "No sessions recorded"
                            color: sshTab.dimText
                            font.pixelSize: 11
                        }
                    }
                }
            }
        }
    }
}
