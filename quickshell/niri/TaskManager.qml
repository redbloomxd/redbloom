import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

// Диспетчер задач в стиле Material 3 Expressive
PopupPanel {
    id: win
    name: "tasks"
    edge: "right"
    pw: 440
    WlrLayershell.keyboardFocus: shown && !Ui.capturing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property string sortBy: "cpu"        // cpu | mem | gpu | net | name
    property string query: ""
    property string selected: ""
    property bool allUsers: false
    property var info: ({ memTotal: 0, memUsed: 0, swapTotal: 0, swapUsed: 0, procs: [] })

    onShownChanged: {
        if (!shown) return
        query = ""; search.text = ""; selected = ""
        rows.clear()
        search.forceActiveFocus()
    }
    onSortByChanged: { selected = ""; sync(true) }
    onQueryChanged: { selected = ""; sync(true) }
    onAllUsersChanged: { selected = ""; sync(true) }

    function size(b) {
        if (b >= 1073741824) return (b / 1073741824).toFixed(1) + I18n.t(" ГБ")
        return Math.round(b / 1048576) + I18n.t(" МБ")
    }

    function rate(b) {
        if (b >= 1048576) return (b / 1048576).toFixed(1) + I18n.t(" МБ/с")
        return Math.round(b / 1024) + I18n.t(" КБ/с")
    }

    // обновляем модель на месте, чтобы строки не пересоздавались и плавно менялись местами
    function sync(reorder) {
        const q = query.toLowerCase().trim()
        const list = info.procs.filter(p => (allUsers || p.own) && (q === "" || p.name.toLowerCase().includes(q) || p.pids.split(" ").includes(q)))
        list.sort((a, b) => sortBy === "name" ? a.name.localeCompare(b.name) : (b[sortBy] - a[sortBy]) || (sortBy === "gpu" ? b.vram - a.vram : 0) || a.name.localeCompare(b.name))

        const keys = {}
        list.forEach(p => keys[p.key] = p)
        for (let i = rows.count - 1; i >= 0; i--)
            if (!keys[rows.get(i).key]) rows.remove(i)

        // пока курсор над списком или строка раскрыта, порядок не трогаем (чтобы не убить не то)
        const frozen = !reorder && (listHover.hovered || selected !== "")
        const find = key => { for (let i = 0; i < rows.count; i++) if (rows.get(i).key === key) return i; return -1 }
        list.forEach((p, i) => {
            const at = find(p.key)
            if (at < 0) rows.insert(frozen ? rows.count : Math.min(i, rows.count), p)
            else {
                rows.set(at, p)
                if (!frozen && at !== i && i < rows.count) rows.move(at, i, 1)
            }
        })
    }

    function signalGroup(pids, sig) {
        Quickshell.execDetached(["kill", "-s", sig].concat(pids.split(" ")))
        selected = ""
    }

    ListModel { id: rows }

    Process {
        running: win.shown
        command: ["python3", Quickshell.shellPath("scripts/procs.py")]
        stdout: SplitParser {
            onRead: line => {
                win.info = JSON.parse(line)
                win.sync(false)
            }
        }
    }

    // ---------- волнистый круговой индикатор ----------
    component Gauge: Rectangle {
        id: g
        property real value: 0
        property string label
        property string sub
        property color ink
        property bool live: false
        property real shownValue: Math.max(0, Math.min(100, value)) / 100
        property real phase: 0
        signal clicked()

        Behavior on shownValue { NumberAnimation { duration: 600; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        Layout.fillWidth: true
        implicitHeight: 144
        radius: gma.pressed ? 16 : (gma.containsMouse ? 44 : 30)
        Behavior on radius { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        scale: gma.pressed ? 0.94 : 1
        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }

        onShownValueChanged: ring.requestPaint()
        onPhaseChanged: ring.requestPaint()
        onInkChanged: ring.requestPaint()

        Timer { interval: 40; repeat: true; running: g.live; onTriggered: g.phase = (g.phase + 0.12) % (Math.PI * 2) }

        Canvas {
            id: ring
            width: 92; height: 92
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 10 }
            onPaint: {
                const c = getContext("2d"), mid = width / 2, r = mid - 7
                const start = -Math.PI / 2, end = start + Math.PI * 2 * g.shownValue, gap = 0.2
                c.reset()
                c.lineWidth = 6; c.lineCap = "round"
                if (end + gap < start + Math.PI * 2 - gap) {
                    c.strokeStyle = Qt.alpha(g.ink, 0.22)
                    c.beginPath(); c.arc(mid, mid, r, end + gap, start + Math.PI * 2 - gap); c.stroke()
                }
                c.strokeStyle = g.ink
                c.beginPath()
                const n = Math.max(2, Math.ceil(160 * g.shownValue))
                for (let i = 0; i <= n; i++) {
                    const a = start + (end - start) * i / n
                    const k = r + Math.sin(a * 11 - g.phase) * 2.4
                    const x = mid + k * Math.cos(a), y = mid + k * Math.sin(a)
                    i === 0 ? c.moveTo(x, y) : c.lineTo(x, y)
                }
                c.stroke()
            }
            Txt { anchors.centerIn: parent; text: Math.round(g.value) + "%"; color: g.ink; font.family: Theme.headFont; font.pixelSize: 20; font.weight: Font.Black }
        }
        Txt { anchors { horizontalCenter: parent.horizontalCenter; top: ring.bottom; topMargin: 2 } text: g.label; color: g.ink; font.weight: Font.Black; font.pixelSize: 13 }
        Txt { anchors { horizontalCenter: parent.horizontalCenter; top: ring.bottom; topMargin: 20 } text: g.sub; color: Qt.alpha(g.ink, 0.75); font.pixelSize: 11 }
        MouseArea { id: gma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: g.clicked() }
    }

    // ---------- кнопка-пилюля ----------
    component Pill: Rectangle {
        id: pill
        property string label
        property bool on: false
        property color bg: Theme.track
        property color ink: Theme.fg
        signal clicked()
        implicitHeight: 40
        implicitWidth: pl.implicitWidth + 24
        radius: pm.pressed ? 8 : (on ? height / 2 : 12)
        color: on ? Theme.accent : (pm.containsMouse ? Qt.tint(bg, Qt.alpha(Theme.fg, 0.1)) : bg)
        Behavior on radius { NumberAnimation { duration: 340; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        Behavior on color { ColorAnimation { duration: 140 } }
        Txt { id: pl; anchors.centerIn: parent; text: pill.label; color: pill.on ? Theme.inkAccent : pill.ink; font.weight: Font.Bold }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    // ---------- заголовок ----------
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        spacing: 10
        Txt { text: I18n.t("Задачи"); font.family: Theme.headFont; font.pixelSize: 28; font.weight: Font.Black; Layout.fillWidth: true }
        Txt {
            visible: win.info.swapTotal > 0
            text: "swap " + win.size(win.info.swapUsed) + " / " + win.size(win.info.swapTotal)
            color: Theme.dim; font.pixelSize: 12
        }
        Btn { size: 34; base: Theme.track; glyph: "\uf00d"; onClicked: Ui.close() }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Gauge {
            label: "CPU"; value: Stats.cpu; live: win.shown
            sub: Stats.cpuTemp > 0 ? Stats.cpuTemp + " °C" : ""
            color: Theme.accentContainer; ink: Theme.inkAccentContainer
            onClicked: win.sortBy = "cpu"
        }
        Gauge {
            label: "GPU"; value: Stats.gpuUtil; live: win.shown
            sub: Stats.vramTotal > 0 ? Stats.gpuTemp + " °C · " + (Stats.vramUsed / 1024).toFixed(1) + I18n.t(" ГБ") : I18n.t("нет данных")
            color: Theme.tertiaryContainer; ink: Theme.inkTertiaryContainer
            onClicked: win.sortBy = "gpu"
        }
        Gauge {
            label: "RAM"; value: Stats.ram; live: win.shown
            sub: win.info.memTotal > 0 ? (win.info.memUsed / 1073741824).toFixed(1) + " / " + win.size(win.info.memTotal) : ""
            color: Theme.accentSoft; ink: Theme.inkAccentSoft
            onClicked: win.sortBy = "mem"
        }
    }

    // ---------- сортировка ----------
    RowLayout {
        Layout.fillWidth: true
        spacing: 4
        Pill { label: "CPU"; on: win.sortBy === "cpu"; onClicked: win.sortBy = "cpu" }
        Pill { label: I18n.t("Память"); on: win.sortBy === "mem"; onClicked: win.sortBy = "mem" }
        Pill { label: "GPU"; on: win.sortBy === "gpu"; onClicked: win.sortBy = "gpu" }
        Pill { label: I18n.t("Сеть"); on: win.sortBy === "net"; onClicked: win.sortBy = "net" }
        Pill { label: I18n.t("Имя"); on: win.sortBy === "name"; onClicked: win.sortBy = "name" }
        Item { Layout.fillWidth: true }
        Pill { label: I18n.t("Все"); on: win.allUsers; onClicked: win.allUsers = !win.allUsers }
    }

    // ---------- процессы ----------
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(180, Math.min(400, (win.screen ? win.screen.height : 900) - 450))
        clip: true
        spacing: 3
        boundsBehavior: Flickable.StopAtBounds
        model: rows
        HoverHandler { id: listHover }

        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220 } }
        move: Transition { NumberAnimation { properties: "y"; duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        displaced: Transition {
            NumberAnimation { properties: "y"; duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring }
            NumberAnimation { property: "opacity"; to: 1; duration: 150 }
        }

        delegate: Rectangle {
            id: row
            required property int index
            required property string key
            required property string name
            required property string pids
            required property bool own
            required property int count
            required property real cpu
            required property real mem
            required property real gpu
            required property real vram
            required property real net
            readonly property bool open: win.selected === key
            readonly property var entry: DesktopEntries.heuristicLookup(name)
            readonly property string icon: Quickshell.iconPath(entry && entry.icon ? entry.icon : name, true)
            // завершение этих процессов закроет сеанс или саму оболочку
            readonly property bool critical: ["niri", "qs", "quickshell", "systemd", "dbus-broker", "dbus-daemon"].indexOf(name) >= 0

            width: list.width
            height: open ? 112 : 60
            clip: true
            Behavior on height { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
            // M3 Expressive: крупные углы по краям группы, мелкие внутри
            readonly property real rTop: open ? 28 : (index === 0 ? 24 : 6)
            readonly property real rBottom: open ? 28 : (index === list.count - 1 ? 24 : 6)
            topLeftRadius: rTop; topRightRadius: rTop
            bottomLeftRadius: rBottom; bottomRightRadius: rBottom
            color: open ? Theme.accentSoft : (rma.containsMouse ? Qt.tint(Theme.card, Qt.alpha(Theme.fg, 0.08)) : Theme.card)
            Behavior on color { ColorAnimation { duration: 140 } }

            MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.selected = row.open ? "" : row.key }

            Item {
                id: badge
                x: 10; y: 10; width: 40; height: 40
                Cookie { anchors.fill: parent; color: row.open ? Theme.accent : Theme.track; lobes: 8; depth: 0.08 }
                IconImage {
                    visible: row.icon !== ""; anchors.centerIn: parent; implicitSize: 24; source: row.icon
                    transform: [
                        Rotation { origin.x: 12; origin.y: 12; angle: Settings.cfg.cookieBob ? Settings.bobAngle : 0 },
                        Translate { y: Settings.cfg.cookieBob ? Settings.bobY : 0 },
                        Scale {
                            origin.x: 12; origin.y: 12
                            xScale: Settings.cfg.cookieTween ? 1 + Settings.tweenS : 1
                            yScale: Settings.cfg.cookieTween ? 1 - Settings.tweenS * 0.8 : 1
                        }
                    ]
                }
                Txt { visible: row.icon === ""; anchors.centerIn: parent; text: row.name.charAt(0).toUpperCase(); color: row.open ? Theme.inkAccent : Theme.fg; font.pixelSize: 16; font.weight: Font.Black }
            }
            Column {
                anchors { left: badge.right; leftMargin: 12; right: stats.left; rightMargin: 8; verticalCenter: badge.verticalCenter }
                spacing: 2
                Txt { width: parent.width; elide: Text.ElideRight; text: row.name; font.weight: Font.Bold; font.pixelSize: 14 }
                Txt { width: parent.width; elide: Text.ElideRight; color: Theme.dim; font.pixelSize: 11; text: row.count > 1 ? I18n.t("процессов: ") + row.count : "PID " + row.pids }
            }
            Column {
                id: stats
                anchors { right: parent.right; rightMargin: 14; verticalCenter: badge.verticalCenter }
                spacing: 2
                Txt { anchors.right: parent.right; text: win.sortBy === "mem" ? win.size(row.mem) : win.sortBy === "gpu" ? Math.round(row.gpu) + "%" : win.sortBy === "net" ? win.rate(row.net) : row.cpu.toFixed(1) + "%"; color: Theme.accent; font.weight: Font.Black; font.pixelSize: 14 }
                Txt { anchors.right: parent.right; text: win.sortBy === "gpu" ? win.size(row.vram) : (win.sortBy === "mem" || win.sortBy === "net") ? row.cpu.toFixed(1) + "%" : win.size(row.mem); color: Theme.dim; font.pixelSize: 11 }
            }

            RowLayout {
                visible: row.height > 62
                opacity: row.open ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200 } }
                anchors { left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10 }
                y: 62
                spacing: 4
                Txt {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    elide: Text.ElideRight
                    color: row.critical ? Theme.danger : Theme.dim
                    font.pixelSize: 11
                    text: !row.own ? I18n.t("Чужой процесс: нет прав") : (row.critical ? I18n.t("Осторожно: закроет сеанс") : "")
                }
                Pill { visible: row.own; label: I18n.t("Завершить"); onClicked: win.signalGroup(row.pids, "TERM") }
                Pill { visible: row.own; label: I18n.t("Убить"); bg: Theme.danger; ink: Theme.solid; onClicked: win.signalGroup(row.pids, "KILL") }
            }
        }
    }

    // ---------- поиск ----------
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 52
        radius: 26
        color: Theme.track
        RowLayout {
            anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
            spacing: 12
            Icon { glyph: "\uf002" }
            TextInput {
                id: search
                // «твинслоп» для текста (Fun → двигать весь текст)
                readonly property bool fxOn: visible && Settings.cfg.cookieTweenText
                transform: [
                    Rotation {
                        origin.x: search.width / 2; origin.y: search.height / 2
                        angle: (search.fxOn && Settings.cfg.cookieBob) ? Settings.bobAngle * 0.4 * Settings.cfg.cookieTextAmount : 0
                    },
                    Translate { y: (search.fxOn && Settings.cfg.cookieBob) ? Settings.bobY * Settings.cfg.cookieTextAmount : 0 },
                    Scale {
                        origin.x: search.width / 2; origin.y: search.height / 2
                        xScale: (search.fxOn && Settings.cfg.cookieTween) ? 1 + Settings.tweenS * 0.6 * Settings.cfg.cookieTextAmount : 1
                        yScale: (search.fxOn && Settings.cfg.cookieTween) ? 1 - Settings.tweenS * 0.5 * Settings.cfg.cookieTextAmount : 1
                    }
                ]
                Layout.fillWidth: true
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: 15
                selectByMouse: true
                onTextChanged: win.query = text
                Keys.onEscapePressed: Ui.close()
                Text { visible: search.text === ""; text: I18n.t("Имя или PID..."); color: Theme.dim; font: search.font }
            }
        }
    }
}
