import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import QtQuick.Dialogs
import QtCore
import org.kde.kirigami as Kirigami
import Island
import "logic.js" as L

QQC.ApplicationWindow {
    id: win

    required property var prefs
    property var calendar: null
    // The AppConfig singleton; passed in so the window also loads without the C++ module (tests).
    property var appConfig: null
    // BlurSettings: KWin's blur strength. Passed in, like appConfig, so tests load without it.
    property var blur: null
    signal tourRequested()

    title: "Dynamic Island settings"
    width: 760
    height: 600
    minimumWidth: 620
    minimumHeight: 400
    // The island is a layer-shell surface, which can't parent a normal window.
    transientParent: null

    // Premium dark "blackout" treatment for the settings UI.
    color: "#07080b"
    palette.window: "#07080b"
    palette.windowText: "#edf0f7"
    palette.base: "#0d1017"
    palette.alternateBase: "#121723"
    palette.text: "#edf0f7"
    palette.button: "#171c28"
    palette.buttonText: "#edf0f7"
    palette.brightText: "#ffffff"
    palette.highlight: "#5b8cff"
    palette.highlightedText: "#ffffff"
    palette.placeholderText: "#8a93a8"
    palette.mid: "#273043"
    palette.dark: "#040507"
    palette.light: "#2e3850"
    palette.toolTipBase: "#121723"
    palette.toolTipText: "#edf0f7"

    readonly property var calendarUrls: L.toList(prefs.calendar.icsUrls)
    readonly property var disabledUrls: L.toList(prefs.calendar.disabled)
    readonly property var hiddenButtons: L.toList(prefs.quickButtons.hidden)
    readonly property var links: L.parseLinks(prefs.tools.links)
    readonly property var knownApps: L.parseKnownApps(prefs.history.known)
    readonly property var offApps: L.toList(prefs.history.off)
    readonly property var urgentApps: L.toList(prefs.fullScreen.urgent)
    readonly property var defaultMoreTools: [
        { key: "clipboard", label: "Clipboard", icon: "edit-paste-symbolic", description: "Search and paste recent clipboard history" },
        { key: "notes", label: "Notes", icon: "document-edit-symbolic", description: "Quick scratchpad with auto-save" },
        { key: "shelf", label: "Shelf", icon: "folder-download-symbolic", description: "Drag & drop temporary file holding shelf" },
        { key: "links", label: "Quick links", icon: "link-symbolic", description: "Fast bookmarks and path launchers" },
        { key: "color", label: "Colour picker", icon: "color-picker-symbolic", description: "Screen pixel color eyedropper & palette" },
        { key: "hud", label: "System HUD", icon: "utilities-system-monitor", description: "Hardware telemetry, CPU/GPU loads & power profile" },
        { key: "audiomaster", label: "Audio Master", icon: "audio-speakers", description: "Audio sink switcher and per-app volume mixer" },
        { key: "displaytools", label: "Display & Screen", icon: "preferences-desktop-display", description: "Screen brightness, Night Light warmth & screenshots" },
        { key: "pomodoro", label: "Pomodoro Focus", icon: "chronometer", description: "Focus work sessions and break intervals" },
        { key: "spotcalc", label: "Calculator", icon: "accessories-calculator", description: "Quick math, unit conversions & programmer bases" },
        { key: "scripts", label: "Script Tiles", icon: "utilities-terminal", description: "Custom executable user script widgets" },
        { key: "iphone", label: "iPhone", icon: "phone-apple", description: "iPhone battery, AirPlay mirroring & actions" }
    ]
    readonly property var hiddenMoreTools: L.toList(prefs.more.hidden)
    readonly property var orderedMoreTools: {
        const order = L.toList(prefs.more.order)
        const map = {}
        for (let t of defaultMoreTools) map[t.key] = t
        const res = []
        for (let k of order) {
            if (map[k]) {
                res.push(map[k])
                delete map[k]
            }
        }
        for (let t of defaultMoreTools) {
            if (map[t.key]) res.push(map[t.key])
        }
        return res
    }
    function saveMoreOrder(list) {
        prefs.more.order = list.map(t => t.key)
    }

    function saveLinks(list) { prefs.tools.links = JSON.stringify(list) }
    function moved(list, from, to) {
        const out = list.slice()
        out.splice(to, 0, out.splice(from, 1)[0])
        return out
    }

    function toggled(list, item, on) {
        const rest = list.filter(x => x !== item)
        return on ? rest.concat([item]) : rest
    }

    property int page: 0

    // Search: matches the text of every label, switch, check box and button on the pages.
    property string query: ""
    // Filled when the query changes, not as a binding: the labels' text isn't bindable from here.
    property var results: []
    onQueryChanged: results = query.trim().length >= 2 ? searchFor(query) : []
    function searchFor(q) {
        const words = q.toLowerCase().trim().split(/\s+/)
        const out = []
        const seen = {}
        for (let i = 0; i < stack.children.length; ++i) {
            const pg = stack.children[i]
            collectText(pg, i, pg.title, words, out, seen)
        }
        return out.slice(0, 40)
    }
    function collectText(item, pageIndex, pageTitle, words, out, seen) {
        // Text fields hold what the user typed, not a setting's name.
        const editable = item.cursorPosition !== undefined
        if (!editable && typeof item.text === "string" && item.text.length > 1 && item.objectName !== "searchSkip") {
            const label = item.text.replace(/:$/, "").replace(/&/g, "")
            const hay = (label + " " + pageTitle).toLowerCase()
            const key = pageIndex + "|" + label
            if (!seen[key] && label !== pageTitle && words.every(w => hay.includes(w))) {
                seen[key] = true
                out.push({ label: label, page: pageIndex, pageTitle: pageTitle, item: item })
            }
        }
        for (let c = 0; c < item.children.length; ++c)
            collectText(item.children[c], pageIndex, pageTitle, words, out, seen)
    }
    // Opens a result's page, scrolls it into view and flashes it.
    function reveal(r) {
        query = ""
        page = r.page
        const pg = stack.children[r.page]
        Qt.callLater(() => {
            const flick = pg.contentItem
            const p = r.item.mapToItem(flick.contentItem, 0, 0)
            flick.contentY = Math.max(0, Math.min(p.y - 40, flick.contentHeight - flick.height))
            const q = r.item.mapToItem(win.contentItem, 0, 0)
            flash.x = q.x - 6
            flash.y = q.y - 4
            flash.width = r.item.width + 12
            flash.height = r.item.height + 8
            flash.target = r.item
            flashAnim.restart()
        })
    }
    readonly property var pages: [
            { label: "Look", icon: "preferences-desktop-theme-global" },
            { label: "Behaviour", icon: "preferences-system-windows-behavior" },
            { label: "Alerts", icon: "preferences-desktop-notification" },
            { label: "When idle", icon: "preferences-desktop-screensaver" },
            { label: "Calendar", icon: "view-calendar" },
            { label: "Weather", icon: "weather-few-clouds" },
            { label: "Quick buttons", icon: "view-grid" },
            { label: "Quick links", icon: "link" },
            { label: "More menu", icon: "overflow-menu" },
            { label: "Pro Tools", icon: "utilities-system-monitor" },
            { label: "General", icon: "preferences-system" }
    ]

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // One page per topic, so no single page turns into a long scroll.
        ColumnLayout {
            Layout.fillHeight: true
            Layout.preferredWidth: 190
            Layout.maximumWidth: 190
            spacing: 0
        Kirigami.SearchField {
            id: search
            objectName: "settingsSearch"
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing
            placeholderText: "Search settings"
            text: win.query
            onTextChanged: win.query = text
            Keys.onReturnPressed: if (win.results.length) win.reveal(win.results[0])
            Keys.onEscapePressed: win.query = ""
        }
        QQC.Label {
            objectName: "searchEmpty"
            visible: win.query.trim().length >= 2 && win.results.length === 0
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.largeSpacing
            text: "Nothing matches."
            opacity: 0.7
            wrapMode: Text.WordWrap
        }
        QQC.ScrollView {
            visible: win.results.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            ListView {
                objectName: "searchResults"
                model: win.results
                delegate: QQC.ItemDelegate {
                    required property var modelData
                    required property int index
                    objectName: "searchResult" + index
                    width: ListView.view.width
                    contentItem: Column {
                        QQC.Label {
                            width: parent.width
                            text: modelData.label
                            elide: Text.ElideRight
                        }
                        QQC.Label {
                            width: parent.width
                            text: modelData.pageTitle
                            font: Kirigami.Theme.smallFont
                            opacity: 0.7
                        }
                    }
                    onClicked: win.reveal(modelData)
                }
            }
        }
        QQC.ScrollView {
            visible: win.query.trim().length < 2
            Layout.fillWidth: true
            Layout.fillHeight: true
            ListView {
                topMargin: Kirigami.Units.smallSpacing
                model: win.pages
                delegate: QQC.ItemDelegate {
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    text: modelData.label
                    icon.name: modelData.icon
                    highlighted: win.page === index
                    onClicked: win.page = index
                }
            }
        }
        }
        Kirigami.Separator { Layout.fillHeight: true }
        StackLayout {
            id: stack
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: win.page
            Page {
                title: "Look"
                Kirigami.FormLayout {
                    Layout.fillWidth: true
                    QQC.ButtonGroup { id: lookGroup }
                    QQC.RadioButton {
                        Kirigami.FormData.label: "Style:"
                        text: "Notch, joined to the top edge"
                        QQC.ButtonGroup.group: lookGroup
                        checked: win.prefs.style.look === "notch"
                        onToggled: win.prefs.style.look = "notch"
                    }
                    QQC.RadioButton {
                        text: "Pill, floating below the edge"
                        QQC.ButtonGroup.group: lookGroup
                        checked: win.prefs.style.look === "pill"
                        onToggled: win.prefs.style.look = "pill"
                    }
                    RowLayout {
                        Kirigami.FormData.label: "Accent colour:"
                        spacing: 8
                        Repeater {
                            model: ["#0a84ff", "#5e5ce6", "#bf5af2", "#ff375f", "#ff453a", "#ff9f0a", "#ffd60a", "#30d158", "#64d2ff", "#8e8e93"]
                            delegate: Rectangle {
                                required property string modelData
                                readonly property bool current: win.prefs.style.accent.toLowerCase() === modelData
                                width: 26
                                height: 26
                                radius: 13
                                color: modelData
                                border.width: current ? 3 : 0
                                border.color: Kirigami.Theme.textColor
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.prefs.style.accent = parent.modelData
                                }
                            }
                        }
                        QQC.Button {
                            text: "Custom…"
                            icon.name: "color-picker"
                            onClicked: accentDialog.open()
                        }
                    }
                    QQC.CheckBox {
                        objectName: "coverTint"
                        text: "Tint music controls with the cover's colour"
                        checked: win.prefs.style.coverTint
                        onToggled: win.prefs.style.coverTint = checked
                    }
                    QQC.ComboBox {
                        objectName: "themePicker"
                        Kirigami.FormData.label: "Colours:"
                        textRole: "label"
                        valueRole: "key"
                        model: [{ key: "dark", label: "Dark" }, { key: "light", label: "Light" }, { key: "system", label: "Follow Plasma" }]
                        currentIndex: Math.max(0, model.findIndex(m => m.key === win.prefs.style.theme))
                        onActivated: win.prefs.style.theme = currentValue
                    }
                    RowLayout {
                        Kirigami.FormData.label: "Island colour:"
                        spacing: 8
                        Repeater {
                            model: ["", "#000000", "#1c1c1e", "#0b1f33", "#1e1033", "#0f2a1d", "#2a1512", "#f2f2f7", "#fff4dc"]
                            delegate: Rectangle {
                                required property string modelData
                                required property int index
                                objectName: "islandColor" + index
                                readonly property bool current: (win.prefs.style.color || "").toLowerCase() === modelData
                                width: 26
                                height: 26
                                radius: 13
                                // The first one is the theme's own colour, shown half dark, half light.
                                color: modelData || "#000000"
                                border.width: current ? 3 : 1
                                border.color: current ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor
                                Rectangle {
                                    visible: parent.modelData === ""
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.rightMargin: parent.border.width
                                    width: parent.width / 2 - parent.border.width
                                    height: parent.height - 2 * parent.border.width
                                    radius: height / 2
                                    color: "#f2f2f7"
                                }
                                QQC.ToolTip.visible: swatchArea.containsMouse
                                QQC.ToolTip.text: modelData === "" ? "The theme's colour" : modelData
                                MouseArea {
                                    id: swatchArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.prefs.style.color = parent.modelData
                                }
                            }
                        }
                        QQC.Button {
                            objectName: "islandColorCustom"
                            text: "Custom…"
                            icon.name: "color-picker"
                            onClicked: islandColorDialog.open()
                        }
                    }
                    ColorDialog {
                        id: islandColorDialog
                        title: "Choose the island's colour"
                        selectedColor: win.prefs.style.color || "#000000"
                        onAccepted: win.prefs.style.color = selectedColor.toString().slice(0, 7)
                    }
                    SliderRow {
                        objectName: "islandOpacity"
                        Kirigami.FormData.label: "Opacity:"
                        from: 20; to: 100; suffix: "%"
                        value: L.islandOpacity(win.prefs.style.opacity, win.prefs.style.translucent)
                        onMoved: v => win.prefs.style.opacity = v
                    }
                    QQC.CheckBox {
                        objectName: "translucent"
                        text: "Blur what shows through"
                        enabled: L.islandOpacity(win.prefs.style.opacity, win.prefs.style.translucent) < 100
                        checked: win.prefs.style.translucent
                        onToggled: {
                            // Old configs have no opacity yet; keep the one they see instead of letting it follow this box.
                            if (win.prefs.style.opacity < 0)
                                win.prefs.style.opacity = L.islandOpacity(-1, win.prefs.style.translucent)
                            win.prefs.style.translucent = checked
                        }
                    }
                    SliderRow {
                        objectName: "blurStrength"
                        Kirigami.FormData.label: "Blur strength:"
                        visible: win.blur !== null
                        enabled: win.blur !== null && win.blur.effect !== "" && win.prefs.style.translucent
                        from: 1; to: 15; suffix: ""
                        value: win.blur ? win.blur.strength : 12
                        onMoved: v => win.blur.strength = v
                    }
                    QQC.Label {
                        visible: win.blur !== null
                        Layout.maximumWidth: 380
                        wrapMode: Text.WordWrap
                        opacity: 0.7
                        font: Kirigami.Theme.smallFont
                        text: win.blur && win.blur.effect === "" ? "No blur effect is running in KWin."
                            : "KWin has one blur strength for every window, so this changes the blur everywhere"
                              + (win.blur && win.blur.effect === "better_blur_dx" ? " (Better Blur DX's setting)." : ".")
                    }
                    QQC.CheckBox {
                        objectName: "liveBars"
                        text: "Level bars follow the sound"
                        checked: win.prefs.style.liveBars
                        onToggled: win.prefs.style.liveBars = checked
                    }
                    ColorDialog {
                        id: accentDialog
                        title: "Choose an accent colour"
                        selectedColor: win.prefs.style.accent
                        onAccepted: win.prefs.style.accent = selectedColor.toString()
                    }
                    Item { Kirigami.FormData.isSection: true }
                    SliderRow {
                        Kirigami.FormData.label: "Height:"
                        from: 24; to: 48; suffix: " px"
                        value: win.prefs.shape.height
                        onMoved: v => win.prefs.shape.height = v
                    }
                    SliderRow {
                        Kirigami.FormData.label: "Width when empty:"
                        from: 100; to: 320; suffix: " px"
                        value: win.prefs.shape.idleWidth
                        onMoved: v => win.prefs.shape.idleWidth = v
                    }
                    SliderRow {
                        Kirigami.FormData.label: "Width with music or timer:"
                        from: 160; to: 420; suffix: " px"
                        value: win.prefs.shape.compactWidth
                        onMoved: v => win.prefs.shape.compactWidth = v
                    }
                    SliderRow {
                        Kirigami.FormData.label: "Corner roundness:"
                        from: 0; to: 20; suffix: " px"
                        value: win.prefs.shape.radius
                        onMoved: v => win.prefs.shape.radius = v
                    }
                    SliderRow {
                        Kirigami.FormData.label: "Curves at the top:"
                        enabled: win.prefs.style.look === "notch"
                        from: 0; to: 16; suffix: " px"
                        value: win.prefs.shape.ears
                        onMoved: v => win.prefs.shape.ears = v
                    }
                    Item { Kirigami.FormData.isSection: true }
                    QQC.CheckBox {
                        Kirigami.FormData.label: "Top of the open panel:"
                        text: "Time"
                        checked: win.prefs.panel.time
                        onToggled: win.prefs.panel.time = checked
                    }
                    QQC.CheckBox {
                        text: "Date"
                        checked: win.prefs.panel.date
                        onToggled: win.prefs.panel.date = checked
                    }
                    QQC.ComboBox {
                        Kirigami.FormData.label: "Clock time format:"
                        enabled: win.prefs.panel.time
                        model: [
                            { label: "24-Hour (14:05)", value: "24h" },
                            { label: "12-Hour (2:05 PM)", value: "12h" }
                        ]
                        textRole: "label"
                        valueRole: "value"
                        currentIndex: win.prefs.panel.clockFormat === "12h" ? 1 : 0
                        onActivated: index => win.prefs.panel.clockFormat = model[index].value
                    }
                    QQC.CheckBox {
                        Kirigami.FormData.label: "Show seconds:"
                        enabled: win.prefs.panel.time
                        text: "Display seconds in the clock (:ss)"
                        checked: win.prefs.panel.showSeconds
                        onToggled: win.prefs.panel.showSeconds = checked
                    }
                }
            }
            Page {
                title: "Behaviour"
                Kirigami.FormLayout {
                    Layout.fillWidth: true
                    SliderRow {
                        Kirigami.FormData.label: "Switch music and timer every:"
                        from: 3; to: 30; suffix: " s"
                        value: win.prefs.behaviour.cycleSeconds
                        onMoved: v => win.prefs.behaviour.cycleSeconds = v
                    }
                    SliderRow {
                        Kirigami.FormData.label: "After a swipe, hold for:"
                        from: 5; to: 60; suffix: " s"
                        value: win.prefs.behaviour.swipeHoldSeconds
                        onMoved: v => win.prefs.behaviour.swipeHoldSeconds = v
                    }
                    SliderRow {
                        Kirigami.FormData.label: "Keep paused music for:"
                        from: 1; to: 60; suffix: " min"
                        value: win.prefs.behaviour.pausedMinutes
                        onMoved: v => win.prefs.behaviour.pausedMinutes = v
                    }
                    QQC.CheckBox {
                        Kirigami.FormData.label: "Missing song covers:"
                        text: "Look up on iTunes (sends the artist and title to Apple)"
                        checked: win.prefs.behaviour.coverLookup
                        onToggled: win.prefs.behaviour.coverLookup = checked
                    }
                    QQC.CheckBox {
                        objectName: "lyricsSwitch"
                        Kirigami.FormData.label: "Lyrics:"
                        text: "Show lyrics in the Music tab (sends the song to lrclib.net when shown)"
                        checked: win.prefs.behaviour.lyrics
                        onToggled: win.prefs.behaviour.lyrics = checked
                    }
                    QQC.ButtonGroup { id: openGroup }
                    QQC.RadioButton {
                        Kirigami.FormData.label: "Open the panel:"
                        text: "On click"
                        QQC.ButtonGroup.group: openGroup
                        checked: !win.prefs.behaviour.openOnHover
                        onToggled: win.prefs.behaviour.openOnHover = false
                    }
                    QQC.RadioButton {
                        text: "When the pointer rests on it"
                        QQC.ButtonGroup.group: openGroup
                        checked: win.prefs.behaviour.openOnHover
                        onToggled: win.prefs.behaviour.openOnHover = true
                    }
                }
            }
            Page {
                title: "Alerts"
                Kirigami.FormLayout {
                    Layout.fillWidth: true
                    Repeater {
                        model: [
                            { key: "levels", label: "Volume and brightness (hides Plasma's box)" },
                            { key: "notifications", label: "Notifications (hides Plasma's popups)" },
                            { key: "privacy", label: "Microphone and camera in use" },
                            { key: "devices", label: "Bluetooth devices connecting" },
                            { key: "meetings", label: "Join button for meetings" },
                            { key: "power", label: "Charger plugged in or out" },
                            { key: "jobs", label: "Downloads and file copies" },
                            { key: "zapfast", label: "ZapFast messages" }
                        ]
                        delegate: QQC.CheckBox {
                            required property var modelData
                            required property int index
                            Kirigami.FormData.label: index === 0 ? "Show:" : ""
                            text: modelData.label
                            checked: win.prefs.show[modelData.key]
                            onToggled: win.prefs.show[modelData.key] = checked
                        }
                    }
                    QQC.CheckBox {
                        objectName: "zapfastCloud"
                        text: "Show ZapFast as notch cloud (instead of island alert)"
                        enabled: win.prefs.show.zapfast
                        checked: win.prefs.show.zapfastBubble
                        onToggled: win.prefs.show.zapfastBubble = checked
                    }
                    QQC.Label {
                        Layout.maximumWidth: 420
                        wrapMode: Text.WordWrap
                        opacity: 0.7
                        font: Kirigami.Theme.smallFont
                        text: "When enabled, ZapFast notifications appear as a cloud forming from the notch (only while the panel is closed) and the island notification alert is suppressed."
                    }

                    // What still comes in front of a full-screen game or film.
                    Item { Kirigami.FormData.isSection: true }
                    Repeater {
                        model: [
                            { key: "levels", label: "Volume and brightness" },
                            { key: "jobs", label: "Downloads and file copies" },
                            { key: "privacy", label: "Microphone and camera in use" },
                            { key: "devices", label: "Bluetooth devices connecting" },
                            { key: "power", label: "Charger plugged in or out" },
                            { key: "allNotifications", label: "Show all notifications" }
                        ]
                        delegate: QQC.CheckBox {
                            required property var modelData
                            required property int index
                            objectName: "fullScreen-" + modelData.key
                            Kirigami.FormData.label: index === 0 ? "Over full-screen apps:" : ""
                            text: modelData.label
                            checked: win.prefs.fullScreen[modelData.key]
                            onToggled: win.prefs.fullScreen[modelData.key] = checked
                        }
                    }
                    ColumnLayout {
                        Kirigami.FormData.label: "Urgent apps:"
                        spacing: 0
                        QQC.Label {
                            visible: win.knownApps.length === 0
                            text: "Apps show up here once they send a notification."
                            opacity: 0.7
                        }
                        Repeater {
                            model: win.knownApps
                            delegate: RowLayout {
                                id: urgent
                                required property var modelData
                                QQC.CheckBox {
                                    id: urgentBox
                                    objectName: "urgentApp-" + urgent.modelData.key
                                    enabled: !win.prefs.fullScreen.allNotifications
                                    checked: win.urgentApps.includes(urgent.modelData.key)
                                    onToggled: win.prefs.fullScreen.urgent = win.toggled(win.urgentApps, urgent.modelData.key, checked)
                                }
                                Kirigami.Icon {
                                    enabled: urgentBox.enabled
                                    implicitWidth: Kirigami.Units.iconSizes.small
                                    implicitHeight: Kirigami.Units.iconSizes.small
                                    source: urgent.modelData.icon || "preferences-desktop-notification"
                                    fallback: "preferences-desktop-notification"
                                }
                                QQC.Label {
                                    enabled: urgentBox.enabled
                                    text: urgent.modelData.name
                                }
                            }
                        }
                    }

                    Item { Kirigami.FormData.isSection: true }
                    QQC.CheckBox {
                        objectName: "historySave"
                        Kirigami.FormData.label: "History:"
                        text: "Save notifications"
                        checked: win.prefs.history.save
                        onToggled: win.prefs.history.save = checked
                    }
                    QQC.ComboBox {
                        objectName: "historyDays"
                        Kirigami.FormData.label: "Keep them for:"
                        enabled: win.prefs.history.save
                        textRole: "label"
                        valueRole: "days"
                        readonly property var choices: [
                            { days: 1, label: "1 day" },
                            { days: 7, label: "7 days" },
                            { days: 30, label: "30 days" }
                        ]
                        model: choices
                        // indexOfValue() gives -1 before the model loads, so the index is found by hand.
                        currentIndex: Math.max(0, choices.findIndex(c => c.days === win.prefs.history.days))
                        onActivated: win.prefs.history.days = currentValue
                    }
                    // Switching a kind or an app off only stops new ones; what is saved stays.
                    Repeater {
                        model: [
                            { key: "system", label: "System" },
                            { key: "apps", label: "Apps" },
                            { key: "others", label: "Others" }
                        ]
                        delegate: ColumnLayout {
                            id: kind
                            required property var modelData
                            required property int index
                            Kirigami.FormData.label: index === 0 ? "Save from:" : ""
                            spacing: 0
                            QQC.CheckBox {
                                objectName: "historyKind-" + kind.modelData.key
                                text: kind.modelData.label
                                enabled: win.prefs.history.save
                                checked: win.prefs.history[kind.modelData.key]
                                onToggled: win.prefs.history[kind.modelData.key] = checked
                            }
                            Repeater {
                                model: win.knownApps.filter(a => a.kind === kind.modelData.key)
                                delegate: RowLayout {
                                    id: app
                                    required property var modelData
                                    Layout.leftMargin: Kirigami.Units.gridUnit * 1.5
                                    QQC.CheckBox {
                                        id: appBox
                                        objectName: "historyApp-" + app.modelData.key
                                        enabled: win.prefs.history.save && win.prefs.history[kind.modelData.key]
                                        checked: !win.offApps.includes(app.modelData.key)
                                        onToggled: win.prefs.history.off = win.toggled(win.offApps, app.modelData.key, !checked)
                                    }
                                    Kirigami.Icon {
                                        enabled: appBox.enabled
                                        implicitWidth: Kirigami.Units.iconSizes.small
                                        implicitHeight: Kirigami.Units.iconSizes.small
                                        source: app.modelData.icon || "preferences-desktop-notification"
                                        fallback: "preferences-desktop-notification"
                                    }
                                    QQC.Label {
                                        enabled: appBox.enabled
                                        text: app.modelData.name
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Page {
                title: "When idle"
                Kirigami.FormLayout {
                    Layout.fillWidth: true
                    QQC.ButtonGroup { id: idleGroup }
                    Repeater {
                        model: [
                            { key: "glances", label: "Glances" },
                            { key: "animation", label: "My animation" },
                            { key: "nothing", label: "Nothing" }
                        ]
                        delegate: QQC.RadioButton {
                            required property var modelData
                            required property int index
                            Kirigami.FormData.label: index === 0 ? "Show:" : ""
                            text: modelData.label
                            QQC.ButtonGroup.group: idleGroup
                            checked: win.prefs.idle.mode === modelData.key
                            onToggled: win.prefs.idle.mode = modelData.key
                        }
                    }
                    QQC.CheckBox {
                        visible: win.prefs.idle.mode === "glances"
                        Kirigami.FormData.label: "Glances:"
                        text: "Events starting in 30 minutes or less"
                        checked: win.prefs.idle.events
                        onToggled: win.prefs.idle.events = checked
                    }
                    QQC.CheckBox {
                        visible: win.prefs.idle.mode === "glances"
                        text: "Battery (warns at 15% or less)"
                        checked: win.prefs.idle.battery
                        onToggled: win.prefs.idle.battery = checked
                    }
                    QQC.CheckBox {
                        visible: win.prefs.idle.mode === "glances"
                        text: "Time"
                        checked: win.prefs.idle.time
                        onToggled: win.prefs.idle.time = checked
                    }
                    QQC.ComboBox {
                        visible: win.prefs.idle.mode === "glances" && win.prefs.idle.time
                        Kirigami.FormData.label: "Glance time format:"
                        model: [
                            { label: "24-Hour (14:05)", value: "24h" },
                            { label: "12-Hour with AM/PM (2:05 PM)", value: "12h" },
                            { label: "12-Hour compact (2:05)", value: "12h-no-ampm" },
                            { label: "Match open panel format", value: "inherit" }
                        ]
                        textRole: "label"
                        valueRole: "value"
                        currentIndex: {
                            const val = win.prefs.idle.clockFormat
                            if (val === "12h") return 1
                            if (val === "12h-no-ampm") return 2
                            if (val === "inherit") return 3
                            return 0
                        }
                        onActivated: index => win.prefs.idle.clockFormat = model[index].value
                    }
                    QQC.CheckBox {
                        visible: win.prefs.idle.mode === "glances" && win.prefs.idle.time
                        text: "Display seconds in glance (:ss)"
                        checked: win.prefs.idle.showSeconds
                        onToggled: win.prefs.idle.showSeconds = checked
                    }
                    QQC.CheckBox {
                        visible: win.prefs.idle.mode === "glances"
                        text: "Weather"
                        checked: win.prefs.idle.weather
                        onToggled: win.prefs.idle.weather = checked
                    }
                    QQC.CheckBox {
                        visible: win.prefs.idle.mode === "glances"
                        text: "Pending system updates"
                        checked: win.prefs.idle.updates
                        onToggled: win.prefs.idle.updates = checked
                    }
                    QQC.CheckBox {
                        visible: win.prefs.idle.mode === "glances"
                        text: "Next task from the To-Do list"
                        checked: win.prefs.idle.todo
                        onToggled: win.prefs.idle.todo = checked
                    }
                    QQC.CheckBox {
                        visible: win.prefs.idle.mode === "glances"
                        text: "Date"
                        checked: win.prefs.idle.date
                        onToggled: win.prefs.idle.date = checked
                    }
                    QQC.CheckBox {
                        visible: win.prefs.idle.mode === "glances"
                        text: "Pomodoro status"
                        checked: win.prefs.idle.pomodoro
                        onToggled: win.prefs.idle.pomodoro = checked
                    }
                    QQC.ComboBox {
                        id: artPicker
                        visible: win.prefs.idle.mode === "animation"
                        Kirigami.FormData.label: "Animation:"
                        readonly property string current: win.prefs.idle.animation || "builtin:aurora"
                        textRole: "label"
                        valueRole: "key"
                        model: [
                            { key: "builtin:aurora", label: "Aurora" },
                            { key: "builtin:wave", label: "Wave" },
                            { key: "builtin:fireflies", label: "Fireflies" },
                            { key: "builtin:cat", label: "Cat" },
                            { key: "file", label: "My own GIF or WebP…" }
                        ]
                        currentIndex: current.startsWith("builtin:") ? Math.max(0, indexOfValue(current)) : 4
                        onActivated: {
                            if (currentValue === "file")
                                animationDialog.open()
                            else
                                win.prefs.idle.animation = currentValue
                        }
                    }
                    RowLayout {
                        visible: win.prefs.idle.mode === "animation" && !artPicker.current.startsWith("builtin:")
                        Kirigami.FormData.label: "File:"
                        QQC.Label {
                            Layout.maximumWidth: 200
                            elide: Text.ElideMiddle
                            text: decodeURIComponent(artPicker.current.split("/").pop())
                        }
                        QQC.Button {
                            text: "Change…"
                            icon.name: "document-open"
                            onClicked: animationDialog.open()
                        }
                    }
                    QQC.Label {
                        visible: win.prefs.idle.mode === "animation"
                        text: "Point at the island to see it play."
                        opacity: 0.7
                        font: Kirigami.Theme.smallFont
                    }
                    QQC.CheckBox {
                        visible: win.prefs.idle.mode === "animation"
                        text: "Only play when the pointer is on the island"
                        checked: win.prefs.idle.animateOnHoverOnly
                        onToggled: win.prefs.idle.animateOnHoverOnly = checked
                    }
                    FileDialog {
                        id: animationDialog
                        title: "Choose an animation"
                        nameFilters: ["Animations (*.gif *.webp)"]
                        onAccepted: win.prefs.idle.animation = selectedFile.toString()
                        onRejected: artPicker.currentIndex = artPicker.current.startsWith("builtin:") ? artPicker.indexOfValue(artPicker.current) : 4
                    }
                }
            }
            Page {
                title: "Calendar"
                Kirigami.FormLayout {
                    Layout.fillWidth: true
                    QQC.ComboBox {
                        objectName: "holidayCountry"
                        Kirigami.FormData.label: "Holidays and festivals:"
                        textRole: "label"
                        valueRole: "key"
                        readonly property string autoKey: L.holidayCountry("auto", Qt.locale().name)
                        model: [{ key: "auto", label: "Automatic" + (autoKey ? " (" + L.holidayLabel(autoKey) + ")" : "") }, { key: "", label: "None" }]
                               .concat(L.HOLIDAY_COUNTRIES.map(c => ({ key: c.key, label: c.label })))
                        currentIndex: Math.max(0, model.findIndex(m => m.key === win.prefs.calendar.holidays))
                        onActivated: win.prefs.calendar.holidays = currentValue
                    }
                    QQC.CheckBox {
                        objectName: "observances"
                        text: "Include festivals and religious days, not only public holidays"
                        enabled: L.holidayCountry(win.prefs.calendar.holidays, Qt.locale().name) !== ""
                        checked: win.prefs.calendar.observances
                        onToggled: win.prefs.calendar.observances = checked
                    }
                    SliderRow {
                        Kirigami.FormData.label: "Check for changes every:"
                        from: 5; to: 120; suffix: " min"
                        value: win.prefs.calendar.refreshMinutes
                        onMoved: v => win.prefs.calendar.refreshMinutes = v
                    }
                    // One child for the whole list: rows added later would otherwise land at the end of the form.
                    ColumnLayout {
                        Kirigami.FormData.label: "Calendars:"
                        Kirigami.FormData.labelAlignment: Qt.AlignTop
                        QQC.Label {
                            visible: win.calendarUrls.length === 0
                            text: "None yet"
                            opacity: 0.7
                        }
                        Repeater {
                            model: win.calendarUrls
                            delegate: RowLayout {
                                required property string modelData
                                QQC.Switch {
                                    text: L.calendarLabel(modelData)
                                    checked: !win.disabledUrls.includes(modelData)
                                    onToggled: win.prefs.calendar.disabled = win.toggled(win.disabledUrls, modelData, !checked)
                                }
                                QQC.ToolButton {
                                    icon.name: "edit-delete-remove"
                                    text: "Remove"
                                    display: QQC.AbstractButton.IconOnly
                                    QQC.ToolTip.text: text
                                    QQC.ToolTip.visible: hovered
                                    onClicked: {
                                        win.prefs.calendar.icsUrls = win.calendarUrls.filter(u => u !== modelData)
                                        win.prefs.calendar.disabled = win.disabledUrls.filter(u => u !== modelData)
                                    }
                                }
                            }
                        }
                    }
                    RowLayout {
                        Kirigami.FormData.label: "Add a calendar:"
                        QQC.TextField {
                            id: newUrl
                            Layout.preferredWidth: 240
                            // It's a secret link, so keep it off the screen.
                            echoMode: TextInput.Password
                            placeholderText: "Secret address in iCal format"
                            onAccepted: addButton.clicked()
                        }
                        QQC.Button {
                            id: addButton
                            text: "Add"
                            enabled: /^https?:\/\//.test(newUrl.text.trim()) && !win.calendarUrls.includes(newUrl.text.trim())
                            onClicked: {
                                win.prefs.calendar.icsUrls = win.calendarUrls.concat([newUrl.text.trim()])
                                newUrl.clear()
                            }
                        }
                    }
                    QQC.Label {
                        text: "Google Calendar → Settings → your calendar → Integrate calendar → Secret address in iCal format."
                        wrapMode: Text.Wrap
                        Layout.maximumWidth: 300
                        opacity: 0.7
                        font: Kirigami.Theme.smallFont
                    }
                    RowLayout {
                        visible: win.calendar !== null && win.calendarUrls.length > 0
                        QQC.Button {
                            text: "Refresh now"
                            icon.name: "view-refresh"
                            onClicked: win.calendar.refresh()
                        }
                        QQC.Label {
                            opacity: 0.7
                            text: !win.calendar || !win.calendar.loaded ? ""
                                : win.calendar.ok ? "Updated " + Qt.formatTime(win.calendar.lastSuccess, "HH:mm")
                                : "Couldn't reach the calendar"
                        }
                    }
                }
            }
            Page {
                title: "Weather"
                Kirigami.FormLayout {
                    Layout.fillWidth: true
                    QQC.ButtonGroup { id: placeGroup }
                    QQC.RadioButton {
                        id: autoPlace
                        Kirigami.FormData.label: "Location:"
                        text: "Find automatically"
                        QQC.ButtonGroup.group: placeGroup
                        checked: win.prefs.weather.city === ""
                        onToggled: win.prefs.weather.city = ""
                    }
                    QQC.RadioButton {
                        id: manualPlace
                        text: win.prefs.weather.city !== "" ? "Use " + win.prefs.weather.city : "Use a city I choose"
                        QQC.ButtonGroup.group: placeGroup
                        checked: win.prefs.weather.city !== ""
                    }
                    RowLayout {
                        visible: manualPlace.checked
                        QQC.TextField {
                            id: cityField
                            Layout.preferredWidth: 200
                            placeholderText: "City name"
                            onAccepted: findButton.clicked()
                        }
                        QQC.Button {
                            id: findButton
                            text: "Find"
                            enabled: cityField.text.trim() !== ""
                            onClicked: win.findCity(cityField.text.trim())
                        }
                    }
                    QQC.Label {
                        id: cityStatus
                        visible: manualPlace.checked && text !== ""
                        opacity: 0.7
                    }
                    QQC.ButtonGroup { id: unitGroup }
                    QQC.RadioButton {
                        Kirigami.FormData.label: "Temperature:"
                        text: "Celsius (°C)"
                        QQC.ButtonGroup.group: unitGroup
                        checked: !win.prefs.weather.fahrenheit
                        onToggled: win.prefs.weather.fahrenheit = false
                    }
                    QQC.RadioButton {
                        text: "Fahrenheit (°F)"
                        QQC.ButtonGroup.group: unitGroup
                        checked: win.prefs.weather.fahrenheit
                        onToggled: win.prefs.weather.fahrenheit = true
                    }
                }
            }
            Page {
                title: "Quick buttons"
                Kirigami.FormLayout {
                    Layout.fillWidth: true
                    Repeater {
                        model: [
                            { key: "battery", label: "Battery" },
                            { key: "volume", label: "Volume" },
                            { key: "wifi", label: "Wi-Fi" },
                            { key: "bluetooth", label: "Bluetooth" },
                            { key: "dnd", label: "Do not disturb" },
                            { key: "awake", label: "Keep screen awake" },
                            { key: "screenshot", label: "Screenshot" },
                            { key: "lock", label: "Lock screen" }
                        ]
                        delegate: QQC.CheckBox {
                            required property var modelData
                            required property int index
                            Kirigami.FormData.label: index === 0 ? "Show:" : ""
                            text: modelData.label
                            checked: !win.hiddenButtons.includes(modelData.key)
                            onToggled: win.prefs.quickButtons.hidden = win.toggled(win.hiddenButtons, modelData.key, !checked)
                        }
                    }
                }
            }
            Page {
                title: "Quick links"
                Kirigami.FormLayout {
                    Layout.fillWidth: true
                    // One child for the whole list: rows added later would otherwise land at the end of the form.
                    ColumnLayout {
                        Kirigami.FormData.label: "Links:"
                        Kirigami.FormData.labelAlignment: Qt.AlignTop
                        QQC.Label {
                            visible: win.links.length === 0
                            text: "None yet"
                            opacity: 0.7
                        }
                        Repeater {
                            model: win.links
                            delegate: RowLayout {
                                required property var modelData
                                required property int index
                                QQC.Label {
                                    Layout.preferredWidth: 220
                                    elide: Text.ElideRight
                                    text: (modelData.name || L.linkName(modelData.url)) + "  ·  " + L.linkName(modelData.url)
                                }
                                QQC.ToolButton {
                                    icon.name: "go-up"
                                    text: "Move up"
                                    display: QQC.AbstractButton.IconOnly
                                    enabled: index > 0
                                    QQC.ToolTip.text: text
                                    QQC.ToolTip.visible: hovered
                                    onClicked: win.saveLinks(win.moved(win.links, index, index - 1))
                                }
                                QQC.ToolButton {
                                    icon.name: "edit-delete-remove"
                                    text: "Remove"
                                    display: QQC.AbstractButton.IconOnly
                                    QQC.ToolTip.text: text
                                    QQC.ToolTip.visible: hovered
                                    onClicked: win.saveLinks(win.links.filter((_, i) => i !== index))
                                }
                            }
                        }
                    }
                    QQC.TextField {
                        id: linkAddress
                        Kirigami.FormData.label: "Add a link:"
                        Layout.preferredWidth: 280
                        placeholderText: "Site or folder, e.g. ~/Documents"
                        onAccepted: addLink.clicked()
                    }
                    RowLayout {
                        QQC.TextField {
                            id: linkName
                            Layout.preferredWidth: 200
                            placeholderText: "Name (optional)"
                            onAccepted: addLink.clicked()
                        }
                        QQC.Button {
                            id: addLink
                            text: "Add"
                            icon.name: "list-add"
                            enabled: linkAddress.text.trim() !== ""
                            onClicked: {
                                const url = L.linkUrl(linkAddress.text, StandardPaths.writableLocation(StandardPaths.HomeLocation).toString())
                                win.saveLinks(win.links.concat([{ name: linkName.text.trim(), url: url }]))
                                linkAddress.clear()
                                linkName.clear()
                            }
                        }
                    }
                    QQC.Label {
                        text: "They open from the island: ⋯ → Quick links."
                        opacity: 0.7
                        font: Kirigami.Theme.smallFont
                    }
                }
            }
            Page {
                title: "More menu"
                Kirigami.FormLayout {
                    Layout.fillWidth: true

                    QQC.ComboBox {
                        Kirigami.FormData.label: "Pinned quick tool:"
                        Kirigami.FormData.labelAlignment: Qt.AlignTop
                        model: win.defaultMoreTools
                        textRole: "label"
                        valueRole: "key"
                        currentIndex: Math.max(0, win.defaultMoreTools.findIndex(t => t.key === win.prefs.panel.extraTool))
                        onActivated: win.prefs.panel.extraTool = currentValue
                    }

                    QQC.Label {
                        text: "The pinned tool appears directly in the top tab bar next to To-Do."
                        opacity: 0.7
                        font: Kirigami.Theme.smallFont
                    }

                    Item { Kirigami.FormData.isSection: true }

                    ColumnLayout {
                        Kirigami.FormData.label: "Tools in More menu:"
                        Kirigami.FormData.labelAlignment: Qt.AlignTop
                        Layout.fillWidth: true
                        spacing: 6

                        QQC.Label {
                            text: "Show, hide, and reorder the tools that appear in the ⋯ (More) menu."
                            opacity: 0.7
                            font: Kirigami.Theme.smallFont
                        }

                        Repeater {
                            model: win.orderedMoreTools
                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                Layout.preferredHeight: 46
                                radius: 8
                                color: (index % 2 === 0) ? Qt.rgba(1, 1, 1, 0.03) : "transparent"
                                border.color: (win.prefs.panel.extraTool === modelData.key) ? palette.accent : "transparent"
                                border.width: 1

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 8

                                    QQC.CheckBox {
                                        checked: !win.hiddenMoreTools.includes(modelData.key)
                                        QQC.ToolTip.text: checked ? "Shown in More menu" : "Hidden from More menu"
                                        QQC.ToolTip.visible: hovered
                                        onToggled: win.prefs.more.hidden = win.toggled(win.hiddenMoreTools, modelData.key, !checked)
                                    }

                                    Rectangle {
                                        width: 28
                                        height: 28
                                        radius: 6
                                        color: win.prefs.panel.extraTool === modelData.key ? palette.accent : palette.button
                                        Kirigami.Icon {
                                            anchors.centerIn: parent
                                            width: 16
                                            height: 16
                                            source: modelData.icon
                                            color: win.prefs.panel.extraTool === modelData.key ? "#ffffff" : palette.windowText
                                            isMask: true
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1

                                        RowLayout {
                                            spacing: 6
                                            QQC.Label {
                                                text: modelData.label
                                                font.weight: Font.DemiBold
                                            }
                                            Rectangle {
                                                visible: win.prefs.panel.extraTool === modelData.key
                                                width: pinBadge.implicitWidth + 8
                                                height: 16
                                                radius: 4
                                                color: palette.accent
                                                Text {
                                                    id: pinBadge
                                                    anchors.centerIn: parent
                                                    text: "PINNED"
                                                    color: "#ffffff"
                                                    font.pixelSize: 9
                                                    font.weight: Font.Bold
                                                }
                                            }
                                        }

                                        QQC.Label {
                                            text: modelData.description || ""
                                            opacity: 0.65
                                            font: Kirigami.Theme.smallFont
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                    }

                                    QQC.ToolButton {
                                        icon.name: "go-up"
                                        text: "Move up"
                                        display: QQC.AbstractButton.IconOnly
                                        enabled: index > 0
                                        QQC.ToolTip.text: "Move up"
                                        QQC.ToolTip.visible: hovered
                                        onClicked: win.saveMoreOrder(win.moved(win.orderedMoreTools, index, index - 1))
                                    }

                                    QQC.ToolButton {
                                        icon.name: "go-down"
                                        text: "Move down"
                                        display: QQC.AbstractButton.IconOnly
                                        enabled: index < win.orderedMoreTools.length - 1
                                        QQC.ToolTip.text: "Move down"
                                        QQC.ToolTip.visible: hovered
                                        onClicked: win.saveMoreOrder(win.moved(win.orderedMoreTools, index, index + 1))
                                    }

                                    QQC.ToolButton {
                                        icon.name: "pin-symbolic"
                                        text: "Pin to tabs"
                                        display: QQC.AbstractButton.IconOnly
                                        checked: win.prefs.panel.extraTool === modelData.key
                                        QQC.ToolTip.text: "Pin this tool to top tabs"
                                        QQC.ToolTip.visible: hovered
                                        onClicked: win.prefs.panel.extraTool = modelData.key
                                    }
                                }
                            }
                        }

                        RowLayout {
                            spacing: 10
                            Layout.topMargin: 8

                            QQC.Button {
                                text: "Show all"
                                icon.name: "visibility"
                                onClicked: win.prefs.more.hidden = []
                            }

                            QQC.Button {
                                text: "Reset order"
                                icon.name: "edit-undo"
                                onClicked: win.prefs.more.order = win.defaultMoreTools.map(t => t.key)
                            }
                        }
                    }
                }
            }
            Page {
                title: "Pro Tools"
                Kirigami.FormLayout {
                    Layout.fillWidth: true

                    Kirigami.Heading {
                        text: "Hardware HUD & Power"
                        level: 3
                    }

                    QQC.Switch {
                        Kirigami.FormData.label: "Live monitoring:"
                        text: "Keep hardware telemetry active in the background"
                        checked: typeof HardwareMonitor !== "undefined" ? HardwareMonitor.activeMode : false
                        onToggled: if (typeof HardwareMonitor !== "undefined") HardwareMonitor.activeMode = checked
                    }

                    QQC.Switch {
                        Kirigami.FormData.label: "Keep awake:"
                        text: "Prevent screen sleep / idle suspend while enabled"
                        checked: typeof HardwareMonitor !== "undefined" ? HardwareMonitor.keepAwake : false
                        onToggled: if (typeof HardwareMonitor !== "undefined") HardwareMonitor.keepAwake = checked
                    }

                    QQC.ComboBox {
                        Kirigami.FormData.label: "Power profile:"
                        model: ["performance", "balanced", "power-saver", "keep-awake"]
                        currentIndex: {
                            if (typeof HardwareMonitor !== "undefined") {
                                const idx = model.indexOf(HardwareMonitor.powerProfile)
                                return idx >= 0 ? idx : 1
                            }
                            return 1
                        }
                        onActivated: index => {
                            if (typeof HardwareMonitor !== "undefined")
                                HardwareMonitor.setPowerProfile(model[index])
                        }
                    }

                    RowLayout {
                        Kirigami.FormData.label: "System snapshot:"
                        QQC.Label {
                            text: typeof HardwareMonitor !== "undefined"
                                  ? ("CPU " + Math.round(HardwareMonitor.cpuUsage) + "% · RAM " + Math.round(HardwareMonitor.ramPercent) + "% · " + HardwareMonitor.uptimeFormatted)
                                  : "Hardware monitor unavailable"
                            opacity: 0.85
                            elide: Text.ElideRight
                            Layout.maximumWidth: 360
                        }
                        QQC.Button {
                            text: "Refresh"
                            icon.name: "view-refresh"
                            onClicked: if (typeof HardwareMonitor !== "undefined") HardwareMonitor.refresh()
                        }
                    }

                    QQC.Label {
                        Layout.maximumWidth: 440
                        wrapMode: Text.WordWrap
                        opacity: 0.75
                        font: Kirigami.Theme.smallFont
                        text: typeof HardwareMonitor !== "undefined"
                              ? ("Load " + HardwareMonitor.loadAverage
                                 + " · Processes " + HardwareMonitor.processCount
                                 + " · Net ↓ " + HardwareMonitor.netDownloadFormatted + " ↑ " + HardwareMonitor.netUploadFormatted
                                 + " · Disk ↓ " + HardwareMonitor.diskReadMbps.toFixed(1) + " MB/s ↑ " + HardwareMonitor.diskWriteMbps.toFixed(1) + " MB/s")
                              : ""
                        visible: typeof HardwareMonitor !== "undefined"
                    }

                    QQC.Label {
                        Layout.maximumWidth: 420
                        wrapMode: Text.WordWrap
                        opacity: 0.7
                        font: Kirigami.Theme.smallFont
                        text: "Use the Hardware HUD tool in the panel for live per-core/GPU/network graphs. Advanced actions below affect the system immediately."
                    }

                    RowLayout {
                        Kirigami.FormData.label: "Quick actions:"
                        QQC.Button {
                            text: "Lock screen"
                            icon.name: "system-lock-screen"
                            onClicked: if (typeof HardwareMonitor !== "undefined") HardwareMonitor.lockScreen()
                        }
                        QQC.Button {
                            text: "Drop caches"
                            icon.name: "edit-clear-all"
                            onClicked: if (typeof HardwareMonitor !== "undefined") HardwareMonitor.dropCaches()
                        }
                    }

                    Kirigami.Heading {
                        text: "Pomodoro Timer"
                        level: 3
                    }

                    RowLayout {
                        Kirigami.FormData.label: "Durations:"
                        QQC.Label { text: "Work"; opacity: 0.8 }
                        QQC.SpinBox {
                            id: pomoWork
                            from: 1; to: 180
                            value: typeof PomodoroTimer !== "undefined" ? PomodoroTimer.workMinutes : 25
                            onValueModified: if (typeof PomodoroTimer !== "undefined") PomodoroTimer.setDurations(value, pomoShort.value, pomoLong.value)
                        }
                        QQC.Label { text: "Short"; opacity: 0.8 }
                        QQC.SpinBox {
                            id: pomoShort
                            from: 1; to: 60
                            value: typeof PomodoroTimer !== "undefined" ? PomodoroTimer.shortBreakMinutes : 5
                            onValueModified: if (typeof PomodoroTimer !== "undefined") PomodoroTimer.setDurations(pomoWork.value, value, pomoLong.value)
                        }
                        QQC.Label { text: "Long"; opacity: 0.8 }
                        QQC.SpinBox {
                            id: pomoLong
                            from: 1; to: 120
                            value: typeof PomodoroTimer !== "undefined" ? PomodoroTimer.longBreakMinutes : 15
                            onValueModified: if (typeof PomodoroTimer !== "undefined") PomodoroTimer.setDurations(pomoWork.value, pomoShort.value, value)
                        }
                        QQC.Label { text: "min" }
                    }

                    RowLayout {
                        Kirigami.FormData.label: "Status:"
                        QQC.Label {
                            text: typeof PomodoroTimer !== "undefined"
                                  ? (PomodoroTimer.formattedTime + " · " + PomodoroTimer.mode
                                     + (PomodoroTimer.running ? " (running)" : PomodoroTimer.paused ? " (paused)" : " (stopped)")
                                     + " · " + PomodoroTimer.completedToday + " today")
                                  : "Pomodoro unavailable"
                            opacity: 0.85
                            elide: Text.ElideRight
                            Layout.maximumWidth: 360
                        }
                    }

                    RowLayout {
                        Kirigami.FormData.label: "Controls:"
                        QQC.Button {
                            text: "Start"
                            icon.name: "media-playback-start"
                            onClicked: if (typeof PomodoroTimer !== "undefined") PomodoroTimer.start()
                        }
                        QQC.Button {
                            text: typeof PomodoroTimer !== "undefined" && PomodoroTimer.paused ? "Resume" : "Pause"
                            icon.name: typeof PomodoroTimer !== "undefined" && PomodoroTimer.paused ? "media-playback-start" : "media-playback-pause"
                            onClicked: {
                                if (typeof PomodoroTimer === "undefined") return
                                if (PomodoroTimer.paused) PomodoroTimer.resume()
                                else if (PomodoroTimer.running) PomodoroTimer.pause()
                            }
                        }
                        QQC.Button {
                            text: "Skip"
                            icon.name: "media-skip-forward"
                            onClicked: if (typeof PomodoroTimer !== "undefined") PomodoroTimer.skip()
                        }
                        QQC.Button {
                            text: "Reset"
                            icon.name: "view-refresh"
                            onClicked: if (typeof PomodoroTimer !== "undefined") PomodoroTimer.reset()
                        }
                    }

                    Kirigami.Heading {
                        text: "Display & Screen"
                        level: 3
                    }

                    SliderRow {
                        Kirigami.FormData.label: "Brightness:"
                        from: 1; to: 100; suffix: "%"
                        value: typeof DisplayControl !== "undefined" ? DisplayControl.brightness : 100
                        onMoved: v => { if (typeof DisplayControl !== "undefined") DisplayControl.brightness = v }
                    }

                    QQC.Switch {
                        Kirigami.FormData.label: "Night Light:"
                        enabled: typeof DisplayControl !== "undefined" ? DisplayControl.nightLightAvailable : false
                        checked: typeof DisplayControl !== "undefined" ? DisplayControl.nightLightRunning : false
                        onToggled: if (typeof DisplayControl !== "undefined") DisplayControl.toggleNightLight()
                    }

                    SliderRow {
                        Kirigami.FormData.label: "Color temperature:"
                        enabled: typeof DisplayControl !== "undefined" && DisplayControl.nightLightRunning
                        from: 2500; to: 6500; suffix: " K"
                        value: typeof DisplayControl !== "undefined" ? DisplayControl.nightLightTemperature : 4500
                        onMoved: v => { if (typeof DisplayControl !== "undefined") DisplayControl.nightLightTemperature = v }
                    }

                    RowLayout {
                        Kirigami.FormData.label: "Capture:"
                        QQC.Button { text: "Area"; icon.name: "select-rectangular"; onClicked: if (typeof DisplayControl !== "undefined") DisplayControl.captureArea() }
                        QQC.Button { text: "Window"; icon.name: "window"; onClicked: if (typeof DisplayControl !== "undefined") DisplayControl.captureWindow() }
                        QQC.Button { text: "Screen"; icon.name: "monitor"; onClicked: if (typeof DisplayControl !== "undefined") DisplayControl.captureFullscreen() }
                        QQC.Button { text: "Record"; icon.name: "media-record"; onClicked: if (typeof DisplayControl !== "undefined") DisplayControl.recordScreen() }
                    }

                    RowLayout {
                        Kirigami.FormData.label: "Color picker:"
                        QQC.Button {
                            text: "Pick color"
                            icon.name: "color-picker"
                            onClicked: if (typeof DisplayControl !== "undefined") DisplayControl.pickColor()
                        }
                        QQC.Label {
                            text: typeof DisplayControl !== "undefined" ? ("Last: " + DisplayControl.lastPickedColor) : ""
                            opacity: 0.8
                        }
                    }

                    Kirigami.Heading {
                        text: "Audio Master & Mixer"
                        level: 3
                    }

                    QQC.ComboBox {
                        Kirigami.FormData.label: "Output device:"
                        model: typeof AudioMaster !== "undefined" ? AudioMaster.sinks : []
                        textRole: "description"
                        valueRole: "name"
                        currentIndex: {
                            if (typeof AudioMaster === "undefined") return -1
                            for (let i = 0; i < model.length; i++)
                                if (model[i].name === AudioMaster.defaultSink) return i
                            return -1
                        }
                        onActivated: if (typeof AudioMaster !== "undefined" && currentValue) AudioMaster.setDefaultSink(currentValue)
                    }

                    SliderRow {
                        Kirigami.FormData.label: "Output volume:"
                        from: 0; to: 150; suffix: "%"
                        value: typeof AudioMaster !== "undefined" ? AudioMaster.sinkVolume : 0
                        onMoved: v => { if (typeof AudioMaster !== "undefined") AudioMaster.setSinkVolume(v) }
                    }

                    RowLayout {
                        Kirigami.FormData.label: "Output mute:"
                        QQC.Switch {
                            checked: typeof AudioMaster !== "undefined" ? AudioMaster.sinkMuted : false
                            onToggled: if (typeof AudioMaster !== "undefined") AudioMaster.toggleSinkMute()
                        }
                        QQC.Label { text: typeof AudioMaster !== "undefined" && AudioMaster.sinkMuted ? "Muted" : "On"; opacity: 0.8 }
                    }

                    QQC.ComboBox {
                        Kirigami.FormData.label: "Input device:"
                        model: typeof AudioMaster !== "undefined" ? AudioMaster.sources : []
                        textRole: "description"
                        valueRole: "name"
                        currentIndex: {
                            if (typeof AudioMaster === "undefined") return -1
                            for (let i = 0; i < model.length; i++)
                                if (model[i].name === AudioMaster.defaultSource) return i
                            return -1
                        }
                        onActivated: if (typeof AudioMaster !== "undefined" && currentValue) AudioMaster.setDefaultSource(currentValue)
                    }

                    SliderRow {
                        Kirigami.FormData.label: "Input volume:"
                        from: 0; to: 150; suffix: "%"
                        value: typeof AudioMaster !== "undefined" ? AudioMaster.sourceVolume : 0
                        onMoved: v => { if (typeof AudioMaster !== "undefined") AudioMaster.setSourceVolume(v) }
                    }

                    RowLayout {
                        Kirigami.FormData.label: "Input status:"
                        QQC.Switch {
                            text: "Mute mic"
                            checked: typeof AudioMaster !== "undefined" ? AudioMaster.sourceMuted : false
                            onToggled: if (typeof AudioMaster !== "undefined") AudioMaster.toggleSourceMute()
                        }
                        QQC.Label {
                            text: typeof AudioMaster !== "undefined"
                                  ? ("Level " + Math.round(AudioMaster.micLevel * 100) + "% · " + AudioMaster.appStreams.length + " app stream(s)")
                                  : ""
                            opacity: 0.8
                        }
                        QQC.Button {
                            text: "Refresh"
                            icon.name: "view-refresh"
                            onClicked: if (typeof AudioMaster !== "undefined") AudioMaster.refresh()
                        }
                    }

                    Kirigami.Heading {
                        text: "Spot Calculator"
                        level: 3
                    }

                    RowLayout {
                        Kirigami.FormData.label: "Expression:"
                        QQC.TextField {
                            id: spotExpr
                            Layout.preferredWidth: 260
                            placeholderText: "e.g. 2*(3+4), 10 km to mi, 0xff + 1"
                            onAccepted: if (typeof SpotCalc !== "undefined") { SpotCalc.input = text; SpotCalc.evaluate() }
                        }
                        QQC.Button {
                            text: "Evaluate"
                            icon.name: "accessories-calculator"
                            onClicked: if (typeof SpotCalc !== "undefined") { SpotCalc.input = spotExpr.text; SpotCalc.evaluate() }
                        }
                    }
                    RowLayout {
                        Kirigami.FormData.label: "Result:"
                        QQC.Label {
                            text: typeof SpotCalc !== "undefined" && SpotCalc.result ? (SpotCalc.result + (SpotCalc.subtext ? "  " + SpotCalc.subtext : "")) : "—"
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            Layout.maximumWidth: 360
                        }
                        QQC.Button {
                            text: "Clear history"
                            icon.name: "edit-clear-history"
                            onClicked: if (typeof SpotCalc !== "undefined") SpotCalc.clearHistory()
                        }
                    }

                    Kirigami.Heading {
                        text: "Custom Scripts & Automation"
                        level: 3
                    }

                    RowLayout {
                        Kirigami.FormData.label: "Scripts:"
                        QQC.Label {
                            text: typeof CustomScripts !== "undefined"
                                  ? (CustomScripts.tiles.length + " tile(s) · " + CustomScripts.scriptsDir)
                                  : "Scripts unavailable"
                            elide: Text.ElideMiddle
                            Layout.maximumWidth: 320
                            opacity: 0.85
                        }
                    }
                    RowLayout {
                        Kirigami.FormData.label: "Manage:"
                        QQC.Button {
                            text: "Open Folder"
                            icon.name: "folder-open"
                            onClicked: if (typeof CustomScripts !== "undefined") CustomScripts.openScriptsFolder()
                        }
                        QQC.Button {
                            text: "Add Sample Script"
                            icon.name: "document-new"
                            onClicked: if (typeof CustomScripts !== "undefined") CustomScripts.createSampleScript()
                        }
                        QQC.Button {
                            text: "Refresh Tiles"
                            icon.name: "view-refresh"
                            onClicked: if (typeof CustomScripts !== "undefined") CustomScripts.refresh()
                        }
                    }
                    QQC.Label {
                        Layout.maximumWidth: 420
                        wrapMode: Text.WordWrap
                        opacity: 0.7
                        font: Kirigami.Theme.smallFont
                        text: "Scripts in the scripts folder output JSON and render as live interactive tiles in the More menu. Use the panel's Scripts tool to run and manage them."
                    }
                }
            }
            Page {
                title: "General"
                Kirigami.FormLayout {
                    Layout.fillWidth: true
                    QQC.Switch {
                        Kirigami.FormData.label: "Start at login:"
                        enabled: win.appConfig !== null
                        checked: win.appConfig ? win.appConfig.autostart : false
                        onToggled: if (win.appConfig) win.appConfig.autostart = checked
                    }
                    QQC.Button {
                        objectName: "tourAgain"
                        Kirigami.FormData.label: "Getting started:"
                        text: "Show the tour again"
                        icon.name: "help-hint"
                        onClicked: win.tourRequested()
                    }
                    QQC.Button {
                        text: "Reset to defaults"
                        icon.name: "edit-reset"
                        onClicked: win.prefs.reset()
                    }
                    QQC.Label {
                        text: "Your calendars and animation file are kept."
                        opacity: 0.7
                        font: Kirigami.Theme.smallFont
                    }

                    Item { Kirigami.FormData.isSection: true }
                    Kirigami.Heading {
                        text: "Diagnostics & paths"
                        level: 3
                    }
                    RowLayout {
                        Kirigami.FormData.label: "Config file:"
                        QQC.Label {
                            text: win.appConfig ? win.appConfig.path : win.prefs.location
                            elide: Text.ElideMiddle
                            Layout.maximumWidth: 360
                            opacity: 0.85
                        }
                    }
                    RowLayout {
                        Kirigami.FormData.label: "Quick actions:"
                        QQC.Button {
                            text: "Open config folder"
                            icon.name: "folder-open"
                            onClicked: {
                                const p = (win.appConfig ? (win.appConfig.path || "") : "").toString()
                                if (p)
                                    Qt.openUrlExternally("file://" + p.substring(0, p.lastIndexOf("/")))
                            }
                        }
                        QQC.Button {
                            text: "Open scripts folder"
                            icon.name: "folder-script"
                            onClicked: if (typeof CustomScripts !== "undefined") CustomScripts.openScriptsFolder()
                        }
                    }
                    QQC.Label {
                        Layout.maximumWidth: 420
                        wrapMode: Text.WordWrap
                        opacity: 0.65
                        font: Kirigami.Theme.smallFont
                        text: "Settings load on demand for faster startup. Pro Tools expose hardware, audio, display, Pomodoro, calculator, and script controls in one place."
                    }
                }
            }
        }
    }

    function findCity(name) {
        cityStatus.text = "Looking…"
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return
            let hit = null
            try {
                const results = JSON.parse(xhr.responseText).results
                hit = results && results.length ? results[0] : null
            } catch (e) {}
            if (xhr.status !== 200 || !hit) {
                cityStatus.text = xhr.status === 200 ? "No city found with that name" : "Couldn't search right now"
                return
            }
            win.prefs.weather.latitude = hit.latitude
            win.prefs.weather.longitude = hit.longitude
            win.prefs.weather.city = hit.name
            cityStatus.text = "Using " + hit.name + (hit.country ? ", " + hit.country : "")
            cityField.clear()
        }
        xhr.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(name))
        xhr.send()
    }

    // The setting a search result led to, flashed for a moment.
    Rectangle {
        id: flash
        property var target: null
        parent: win.contentItem
        z: 100
        radius: 6
        color: "transparent"
        border.color: Kirigami.Theme.highlightColor
        border.width: 2
        opacity: 0
        SequentialAnimation {
            id: flashAnim
            NumberAnimation { target: flash; property: "opacity"; to: 1; duration: 120 }
            PauseAnimation { duration: 900 }
            NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 400 }
        }
    }

    component Page: QQC.ScrollView {
        id: pageView
        property string title
        default property alias content: column.data
        contentWidth: availableWidth
        ColumnLayout {
            id: column
            width: pageView.availableWidth
            spacing: Kirigami.Units.largeSpacing
            Kirigami.Heading {
                Layout.topMargin: Kirigami.Units.largeSpacing * 2
                Layout.leftMargin: Kirigami.Units.largeSpacing * 3
                text: pageView.title
                level: 2
                color: "#f5f7ff"
            }
            QQC.Label {
                Layout.leftMargin: Kirigami.Units.largeSpacing * 3
                Layout.rightMargin: Kirigami.Units.largeSpacing * 3
                Layout.bottomMargin: Kirigami.Units.smallSpacing
                text: "Dynamic Island Pro · Premium settings"
                opacity: 0.45
                font: Kirigami.Theme.smallFont
                visible: pageView.title === "Look"
            }
        }
    }

    component SliderRow: RowLayout {
        id: row
        property int from
        property int to
        property int value
        property string suffix
        signal moved(int v)
        QQC.Slider {
            Layout.preferredWidth: 200
            from: row.from
            to: row.to
            stepSize: 1
            value: row.value
            onMoved: row.moved(Math.round(value))
        }
        QQC.Label {
            text: row.value + row.suffix
            Layout.minimumWidth: 60
        }
    }
}
