import QtQuick
import QtQuick.Controls as QQC
import org.kde.kirigami as Kirigami

Item {
    id: devTab
    implicitWidth: 640
    implicitHeight: 420

    property var dash: null
    property string filterText: ""

    readonly property var repos: dash ? dash.repos : []
    readonly property var visibleRepos: {
        if (!filterText)
            return repos
        const needle = filterText.toLowerCase()
        return repos.filter(repo => ((repo.name || "") + " " + (repo.branch || "") + " " + (repo.lastCommit || "")).toLowerCase().indexOf(needle) >= 0)
    }
    readonly property color cardBg: Qt.rgba(palette.base.r, palette.base.g, palette.base.b, 0.55)
    readonly property color cardBorder: Qt.rgba(palette.windowText.r, palette.windowText.g, palette.windowText.b, 0.10)
    readonly property color faintFill: Qt.rgba(palette.windowText.r, palette.windowText.g, palette.windowText.b, 0.05)
    readonly property color dimText: palette.placeholderText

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
                    GradientStop { position: 0.0; color: "#8b5cf6" }
                    GradientStop { position: 1.0; color: "#06b6d4" }
                }
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 17
                    height: 17
                    source: "utilities-terminal"
                    color: "#ffffff"
                    isMask: true
                }
            }

            Column {
                id: titleColumn
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Text {
                    text: "Developer Dashboard"
                    color: palette.windowText
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
                Text {
                    text: {
                        const count = dash ? dash.repoCount : 0
                        let line = "~/Projects · " + count + (count === 1 ? " repository" : " repositories")
                        if (dash && dash.scanning)
                            line += " · scanning…"
                        else if (dash && dash.lastScan)
                            line += " · updated " + dash.lastScan
                        return line
                    }
                    color: devTab.dimText
                    font.pixelSize: 10
                }
            }

            Item { width: Math.max(0, headerRow.width - 32 - 10 - titleColumn.implicitWidth - 10 - refreshPill.width); height: 1 }

            Pill {
                id: refreshPill
                height: 26
                primary: true
                iconName: "view-refresh"
                text: dash && dash.scanning ? "Scanning" : "Refresh"
                onClicked: if (dash) dash.refresh()
            }
        }

        // KPI strip
        Row {
            id: kpiRow
            width: parent.width
            spacing: 8

            Repeater {
                model: [
                    { label: "REPOS", value: dash ? String(dash.repoCount) : "–", fraction: -1, accent: "#38bdf8", icon: "git-branch" },
                    { label: "DIRTY", value: dash ? String(dash.dirtyCount) : "–", fraction: -1, accent: "#f59e0b", icon: "dialog-warning" },
                    { label: "CHANGES", value: dash ? String(dash.changedCount) : "–", fraction: -1, accent: "#f472b6", icon: "document-edit" },
                    { label: "CPU", value: dash ? dash.cpuPercent.toFixed(0) + "%" : "–", fraction: dash ? dash.cpuPercent / 100 : 0, accent: "#34d399", icon: "cpu" },
                    { label: "RAM", value: dash ? dash.memPercent.toFixed(0) + "%" : "–", fraction: dash ? dash.memPercent / 100 : 0, accent: "#a78bfa", icon: "memory" },
                    { label: "DISK", value: dash ? dash.diskPercent.toFixed(0) + "%" : "–", fraction: dash ? dash.diskPercent / 100 : 0, accent: "#fbbf24", icon: "drive-harddisk" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    width: (kpiRow.width - 5 * kpiRow.spacing) / 6
                    height: 66
                    radius: 10
                    color: devTab.cardBg
                    border.color: devTab.cardBorder
                    border.width: 1

                    Column {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 3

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
                                color: devTab.dimText
                                font.pixelSize: 8
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.6
                            }
                        }

                        Text {
                            text: modelData.value
                            color: palette.windowText
                            font.pixelSize: 18
                            font.weight: Font.DemiBold
                            font.features: { "tnum": 1 }
                        }

                        Rectangle {
                            width: parent.width
                            height: 3
                            radius: 1.5
                            color: devTab.faintFill
                            visible: modelData.fraction >= 0

                            Rectangle {
                                width: parent.width * Math.min(1, Math.max(0, modelData.fraction))
                                height: parent.height
                                radius: 1.5
                                color: modelData.accent
                            }
                        }
                    }
                }
            }
        }

        // Repo list + commit feed
        Row {
            id: contentRow
            width: parent.width
            height: parent.height - headerRow.height - kpiRow.height - footerRow.height - 3 * parent.spacing
            spacing: 10

            Rectangle {
                id: repoPanel
                width: (contentRow.width - contentRow.spacing) * 0.56
                height: contentRow.height
                radius: 12
                color: devTab.cardBg
                border.color: devTab.cardBorder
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
                            width: 14
                            height: 14
                            source: "git-branch"
                            color: "#f59e0b"
                            isMask: true
                        }
                        Text {
                            text: "Repositories"
                            color: palette.windowText
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Item { width: Math.max(0, parent.width - 14 - 6 - 82 - 6 - 70); height: 1 }
                        Text {
                            text: devTab.visibleRepos.length + (devTab.filterText ? " / " + devTab.repos.length : "")
                            color: devTab.dimText
                            font.pixelSize: 10
                            font.features: { "tnum": 1 }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 26
                        radius: 6
                        color: palette.window
                        border.color: devTab.cardBorder
                        border.width: 1

                        Kirigami.Icon {
                            id: filterIcon
                            anchors.left: parent.left
                            anchors.leftMargin: 7
                            anchors.verticalCenter: parent.verticalCenter
                            width: 12
                            height: 12
                            source: "edit-find"
                            color: devTab.dimText
                            isMask: true
                        }
                        TextInput {
                            id: filterInput
                            anchors.left: filterIcon.right
                            anchors.leftMargin: 5
                            anchors.right: parent.right
                            anchors.rightMargin: 7
                            anchors.verticalCenter: parent.verticalCenter
                            color: palette.windowText
                            font.pixelSize: 11
                            clip: true
                            onTextChanged: devTab.filterText = text
                        }
                        Text {
                            anchors.left: filterIcon.right
                            anchors.leftMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            visible: filterInput.text.length === 0
                            text: "Filter repositories…"
                            color: devTab.dimText
                            font.pixelSize: 11
                        }
                    }

                    ListView {
                        id: repoList
                        width: parent.width
                        height: parent.height - 26 - 7 - 26 - 7 - 16
                        clip: true
                        spacing: 3
                        model: devTab.visibleRepos
                        QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }

                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            width: ListView.view.width
                            height: 54
                            radius: 8
                            color: repoMouse.containsMouse ? devTab.faintFill : (index % 2 ? "transparent" : Qt.rgba(palette.windowText.r, palette.windowText.g, palette.windowText.b, 0.025))

                            Rectangle {
                                width: 3
                                height: parent.height - 12
                                anchors.left: parent.left
                                anchors.leftMargin: 3
                                anchors.verticalCenter: parent.verticalCenter
                                radius: 1.5
                                color: modelData.dirty ? "#f59e0b" : "#22c55e"
                            }

                            Column {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.right: timeColumn.left
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Row {
                                    width: parent.width
                                    spacing: 5
                                    Text {
                                        width: Math.min(implicitWidth, parent.width - 90)
                                        text: modelData.name
                                        color: palette.windowText
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: modelData.dirty
                                        width: dirtyText.implicitWidth + 8
                                        height: 14
                                        radius: 7
                                        color: Qt.rgba(245 / 255, 158 / 255, 11 / 255, 0.18)
                                        Text {
                                            id: dirtyText
                                            anchors.centerIn: parent
                                            text: modelData.changedFiles + " changed"
                                            color: "#f59e0b"
                                            font.pixelSize: 8
                                            font.weight: Font.DemiBold
                                        }
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Math.max(0, parent.width - parent.children[0].width - 5 - (modelData.dirty ? dirtyText.implicitWidth + 13 : 0))
                                        text: modelData.branch + (modelData.ahead > 0 ? " ↑" + modelData.ahead : "") + (modelData.behind > 0 ? " ↓" + modelData.behind : "")
                                        color: "#f59e0b"
                                        font.pixelSize: 9
                                        font.family: "monospace"
                                        elide: Text.ElideRight
                                    }
                                }

                                Text {
                                    width: parent.width
                                    text: modelData.lastCommit || "No commits yet"
                                    color: devTab.dimText
                                    font.pixelSize: 9
                                    elide: Text.ElideRight
                                }
                            }

                            Column {
                                id: timeColumn
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1
                                Text {
                                    anchors.right: parent.right
                                    text: modelData.lastTime || ""
                                    color: devTab.dimText
                                    font.pixelSize: 8
                                }
                                Text {
                                    anchors.right: parent.right
                                    text: modelData.lastHash || ""
                                    color: "#a855f7"
                                    font.pixelSize: 8
                                    font.family: "monospace"
                                }
                            }

                            MouseArea {
                                id: repoMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (devTab.dash) devTab.dash.openRepo(modelData.path)
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: repoList.count === 0
                            text: dash && dash.scanning ? "Scanning repositories…" : "No repositories found"
                            color: devTab.dimText
                            font.pixelSize: 11
                        }
                    }
                }
            }

            Rectangle {
                id: commitPanel
                width: contentRow.width - repoPanel.width - contentRow.spacing
                height: contentRow.height
                radius: 12
                color: devTab.cardBg
                border.color: devTab.cardBorder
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
                            width: 14
                            height: 14
                            source: "vcs-commit"
                            color: "#22c55e"
                            isMask: true
                        }
                        Text {
                            text: "Recent commits"
                            color: palette.windowText
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Item { width: Math.max(0, parent.width - 14 - 6 - 110 - 6 - 50); height: 1 }
                        Text {
                            text: dash ? dash.recentCommits.length : 0
                            color: devTab.dimText
                            font.pixelSize: 10
                            font.features: { "tnum": 1 }
                        }
                    }

                    ListView {
                        id: commitList
                        width: parent.width
                        height: parent.height - 26
                        clip: true
                        spacing: 2
                        model: dash ? dash.recentCommits : []
                        QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }

                        delegate: Item {
                            required property var modelData
                            required property int index
                            width: ListView.view.width
                            height: 42

                            Rectangle {
                                x: 3
                                y: 9
                                width: 6
                                height: 6
                                radius: 3
                                color: "#22c55e"
                            }
                            Rectangle {
                                x: 5.5
                                y: 18
                                width: 1
                                height: parent.height - 20
                                color: devTab.cardBorder
                                visible: index < commitList.count - 1
                            }

                            Column {
                                anchors.left: parent.left
                                anchors.leftMargin: 17
                                anchors.right: commitTime.left
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1

                                Row {
                                    spacing: 5
                                    Text {
                                        text: modelData.repo
                                        color: "#f59e0b"
                                        font.pixelSize: 9
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        text: modelData.hash
                                        color: "#a855f7"
                                        font.pixelSize: 9
                                        font.family: "monospace"
                                    }
                                }
                                Text {
                                    width: parent.width
                                    text: modelData.message
                                    color: palette.windowText
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                }
                            }

                            Text {
                                id: commitTime
                                anchors.right: parent.right
                                anchors.rightMargin: 2
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.time
                                color: devTab.dimText
                                font.pixelSize: 8
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: commitList.count === 0
                            text: dash && dash.scanning ? "Collecting commits…" : "No commits"
                            color: devTab.dimText
                            font.pixelSize: 11
                        }
                    }
                }
            }

        }

        // Footer
        Row {
            id: footerRow
            width: parent.width
            spacing: 16
            Text {
                text: "LOAD " + (dash ? dash.loadText : "–")
                color: devTab.dimText
                font.pixelSize: 9
                font.family: "monospace"
            }
            Text {
                text: "UP " + (dash ? dash.uptimeText : "–")
                color: devTab.dimText
                font.pixelSize: 9
                font.family: "monospace"
            }
            Text {
                text: dash ? dash.kernelText : ""
                color: devTab.dimText
                font.pixelSize: 9
                font.family: "monospace"
            }
            Text {
                text: dash && dash.memText ? "RAM " + dash.memText : ""
                color: devTab.dimText
                font.pixelSize: 9
                font.family: "monospace"
            }
            Text {
                text: dash && dash.diskText ? "DISK " + dash.diskText : ""
                color: devTab.dimText
                font.pixelSize: 9
                font.family: "monospace"
            }
        }
    }
}
