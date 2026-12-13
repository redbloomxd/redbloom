import Quickshell
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

// Дашборд в стиле Material 3 Expressive
PopupPanel {
    id: db
    name: "dashboard"
    edge: "top"
    pw: 900
    property var view: new Date()
    property int tab: 0
    readonly property var loc: I18n.locale

    onShownChanged: if (shown) { view = new Date(); Weather.refresh(); SysInfo.refresh() }

    // ---------- переиспользуемые куски ----------

    // карточка, которая пружинисто "выпрыгивает" при открытии
    component Card: Rectangle {
        id: card
        property int order: 0
        readonly property bool open: Ui.panel === "dashboard"
        radius: Theme.cardR
        color: Theme.card
        border.width: Theme.borderW
        border.color: Theme.border
        scale: open ? 1 : (Theme.nothing ? 0.97 : 0.84)
        Behavior on scale {
            SequentialAnimation {
                PauseAnimation { duration: card.order * 40 }
                NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring }
            }
        }
    }

    // кнопка, меняющая форму при нажатии
    component Key: Rectangle {
        id: k
        property string glyph
        property color ink: Theme.fg
        property color bg: Theme.track
        property real round: height / 2
        property real iconSize: 16
        signal clicked()
        implicitWidth: 44; implicitHeight: 44
        radius: Theme.nothing ? height / 2 : (km.pressed ? height * 0.2 : round)
        border.width: Theme.borderW
        border.color: Theme.border
        color: km.containsMouse ? Qt.tint(bg, Qt.alpha(ink, 0.1)) : bg
        scale: km.pressed ? 0.92 : 1
        Behavior on radius { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        Behavior on implicitWidth { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        Icon { anchors.centerIn: parent; glyph: k.glyph; color: k.ink; size: k.iconSize }
        MouseArea { id: km; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: k.clicked() }
    }

    // обложка в фигурной маске
    component Art: Item {
        id: art
        property real sz: 120
        property int lobes: 10
        implicitWidth: sz; implicitHeight: sz
        // эффекты Fun применяются ко всей обложке сразу, чтобы маска и картинка не разъезжались
        transform: [
            Translate { y: (art.visible && Settings.cfg.cookieBob) ? Settings.bobY : 0 },
            Scale {
                origin.x: art.width / 2; origin.y: art.height / 2
                xScale: (art.visible && Settings.cfg.cookieTween) ? 1 + Settings.tweenS : 1
                yScale: (art.visible && Settings.cfg.cookieTween) ? 1 - Settings.tweenS * 0.8 : 1
            }
        ]

        Cookie { fx: false; anchors.fill: parent; color: Theme.accent; lobes: art.lobes; depth: 0.05 }
        Cookie { fx: false; id: mask; anchors.fill: parent; color: "black"; lobes: art.lobes; depth: 0.05; visible: false; layer.enabled: true }
        Image {
            anchors.fill: parent
            source: Media.artUrl
            sourceSize.width: art.sz; sourceSize.height: art.sz
            fillMode: Image.PreserveAspectCrop
            visible: Media.artUrl !== ""
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: mask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }
        }
        Icon {
            anchors.centerIn: parent
            visible: Media.artUrl === ""
            glyph: "\uf001"
            size: art.sz / 3
            color: Theme.inkAccent
        }
    }

    // толстый слайдер M3 с разрывом и ручкой
    component XSlider: ColumnLayout {
        id: s
        property real value: 0
        property string glyph
        property bool dimmed: false
        signal moved(real v)
        signal iconClicked()
        spacing: 10

        Item {
            id: tr
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 44
            readonly property real v: Math.max(0, Math.min(1, s.value))
            readonly property real pos: (1 - v) * (height - 6)
            readonly property color tint: s.dimmed ? Theme.faint : Theme.accent

            Rectangle {
                width: parent.width
                height: Math.max(0, tr.pos - 5)
                visible: height > 2
                color: Theme.accentSoft
                topLeftRadius: 16; topRightRadius: 16
                bottomLeftRadius: 4; bottomRightRadius: 4
            }
            Rectangle {
                x: -3; y: tr.pos
                width: parent.width + 6; height: 6; radius: 3
                color: tr.tint
            }
            Rectangle {
                y: tr.pos + 11
                width: parent.width
                height: Math.max(0, parent.height - y)
                visible: height > 2
                color: tr.tint
                topLeftRadius: 4; topRightRadius: 4
                bottomLeftRadius: 16; bottomRightRadius: 16
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                function setFrom(my) { s.moved(Math.max(0, Math.min(1, 1 - (my - 3) / (height - 6)))) }
                onPressed: m => setFrom(m.y)
                onPositionChanged: m => { if (pressed) setFrom(m.y) }
                onWheel: w => s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
            }
        }
        Key {
            Layout.alignment: Qt.AlignHCenter
            implicitHeight: 36
            glyph: s.glyph
            bg: s.dimmed ? Theme.track : Theme.accentSoft
            ink: s.dimmed ? Theme.faint : Theme.inkAccentSoft
            round: s.dimmed ? 10 : 18
            onClicked: s.iconClicked()
        }
    }

    component PerfCard: Card {
        id: pc
        property string glyph
        property string label
        property real value: 0
        property string extra: ""
        property color ink: Theme.fg
        property int lobes: 8
        property bool live: false
        Layout.fillWidth: true; Layout.fillHeight: true
        Layout.preferredWidth: 1; Layout.preferredHeight: 1
        ColumnLayout {
            anchors { fill: parent; margins: 20 }
            spacing: 4
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Item {
                    implicitWidth: 44; implicitHeight: 44
                    Cookie { anchors.fill: parent; color: Qt.alpha(pc.ink, 0.16); lobes: pc.lobes; depth: 0.08 }
                    Icon { anchors.centerIn: parent; glyph: pc.glyph; color: pc.ink; size: 17 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Txt { text: pc.label; color: pc.ink; font.pixelSize: 15; font.weight: Font.Bold }
                    Txt { text: pc.extra; visible: text !== ""; color: Qt.alpha(pc.ink, 0.75) }
                }
                Num {
                    text: Math.round(pc.value) + "%"
                    color: pc.ink
                    pixelSize: 52
                }
            }
            Item { Layout.fillHeight: true }
            WavyBar {
                Layout.fillWidth: true
                value: pc.value / 100
                moving: pc.live
                active: pc.ink
                rest: Qt.alpha(pc.ink, 0.22)
            }
        }
    }

    // ---------- вкладки: связанная группа кнопок ----------
    Row {
        Layout.alignment: Qt.AlignHCenter
        spacing: 4
        Repeater {
            model: [
                { g: "\uf009", t: I18n.t("Обзор") },
                { g: "\uf001", t: I18n.t("Медиа") },
                { g: "\uf625", t: I18n.t("Система") }
            ]
            delegate: Rectangle {
                id: tabBtn
                required property var modelData
                required property int index
                readonly property bool sel: db.tab === index
                readonly property real outer: 22
                readonly property real inner: Theme.nothing ? 22 : (sel ? 22 : (tm.pressed ? 4 : 8))
                width: sel ? 176 : 132
                height: 44
                color: sel ? Theme.accent : (tm.containsMouse ? Qt.tint(Theme.card, Theme.hover) : Theme.card)
                topLeftRadius: index === 0 ? outer : inner
                bottomLeftRadius: index === 0 ? outer : inner
                topRightRadius: index === 2 ? outer : inner
                bottomRightRadius: index === 2 ? outer : inner
                Behavior on width { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                Behavior on color { ColorAnimation { duration: 150 } }
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Icon { glyph: tabBtn.modelData.g; color: tabBtn.sel ? Theme.inkAccent : Theme.dim }
                    Txt {
                        text: tabBtn.modelData.t
                        font.weight: Font.Bold
                        color: tabBtn.sel ? Theme.inkAccent : Theme.dim
                    }
                }
                MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: db.tab = tabBtn.index }
            }
        }
    }

    StackLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 388
        currentIndex: db.tab

        // =================== ОБЗОР ===================
        ColumnLayout {
            opacity: StackLayout.isCurrentItem ? 1 : 0
            transform: Translate { x: (0 - db.tab) * 60; Behavior on x { NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } } }
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.preferredHeight: 104
                Layout.minimumHeight: 104
                Layout.maximumHeight: 104
                spacing: 10

                // ---- погода ----
                Card {
                    order: 0
                    color: Theme.accentSoft
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                    RowLayout {
                        anchors { fill: parent; leftMargin: 16; rightMargin: 24 }
                        spacing: 18
                        Item {
                            implicitWidth: 76; implicitHeight: 76
                            Cookie {
                                anchors.fill: parent
                                color: Theme.accent
                                lobes: 8; depth: 0.09
                                NumberAnimation on rotation { from: 0; to: 360; duration: 24000; loops: Animation.Infinite; running: db.shown && db.tab === 0 }
                            }
                            Icon { anchors.centerIn: parent; glyph: Weather.glyph; color: Theme.inkAccent; size: 28 }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Txt {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                color: Theme.inkAccentSoft
                                font.pixelSize: 14; font.weight: Font.Bold
                                text: Weather.ok ? Weather.desc : I18n.t("Нет данных о погоде")
                            }
                            Txt {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                color: Qt.alpha(Theme.inkAccentSoft, 0.75)
                                text: Weather.ok ? Weather.city : ""
                            }
                        }
                        Num {
                            text: Weather.ok ? Weather.temp + "\u00b0" : "\u2014"
                            color: Theme.inkAccentSoft
                            pixelSize: 56
                        }
                    }
                }

                // ---- о системе ----
                Card {
                    order: 1
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                    RowLayout {
                        anchors { fill: parent; leftMargin: 16; rightMargin: 20 }
                        spacing: 18
                        Item {
                            implicitWidth: 72; implicitHeight: 72
                            Cookie { anchors.fill: parent; color: Theme.accentContainer; lobes: 12; depth: 0.05 }
                            Icon { anchors.centerIn: parent; glyph: "\uf007"; color: Theme.inkAccentContainer; size: 26 }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Txt { text: SysInfo.user; font.pixelSize: 18; font.weight: Font.Black }
                            Txt { text: SysInfo.os; Layout.fillWidth: true; elide: Text.ElideRight; color: Theme.dim }
                            Txt { text: I18n.t("niri \u00b7 в сети ") + SysInfo.uptime; color: Theme.accent; font.weight: Font.DemiBold }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                spacing: 10

                // ---- часы ----
                Card {
                    order: 2
                    color: Theme.accentContainer
                    radius: width / 2
                    Layout.preferredWidth: 130
                    Layout.fillHeight: true
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Theme.nothing ? 8 : -18
                        Num {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(Clock.date, Theme.hh)
                            color: Theme.inkAccentContainer
                            pixelSize: 72
                        }
                        Num {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(Clock.date, "mm")
                            color: Theme.nothing ? Theme.danger : Theme.accent
                            pixelSize: 72
                        }
                        Txt {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: Theme.nothing ? 10 : 30
                            text: db.loc.toString(Clock.date, "dddd")
                            color: Theme.inkAccentContainer
                            font.pixelSize: 12; font.weight: Font.Bold
                        }
                    }
                }

                // ---- календарь ----
                Card {
                    order: 3
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                    ColumnLayout {
                        anchors { fill: parent; margins: 14 }
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            Txt {
                                Layout.fillWidth: true
                                Layout.leftMargin: 6
                                id: monthTitle
                                text: db.loc.standaloneMonthName(db.view.getMonth()) + " " + db.view.getFullYear()
                                transform: [
                                    Translate { y: (monthTitle.visible && Settings.cfg.cookieBob) ? Settings.bobY * 0.5 : 0 },
                                    Scale { xScale: (monthTitle.visible && Settings.cfg.cookieTween) ? 1 + Settings.tweenS * 0.2 : 1; yScale: (monthTitle.visible && Settings.cfg.cookieTween) ? 1 - Settings.tweenS * 0.4 : 1 }
                                ]
                                font.pixelSize: 15; font.weight: Font.Black
                            }
                            Key {
                                implicitWidth: 32; implicitHeight: 28; glyph: "\uf053"; iconSize: 13
                                onClicked: db.view = new Date(db.view.getFullYear(), db.view.getMonth() - 1, 1)
                            }
                            Key {
                                implicitWidth: 32; implicitHeight: 28; glyph: "\uf054"; iconSize: 13
                                onClicked: db.view = new Date(db.view.getFullYear(), db.view.getMonth() + 1, 1)
                            }
                        }
                        GridLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            columns: 7
                            rowSpacing: 0
                            columnSpacing: 2
                            Repeater {
                                model: [I18n.t("Пн"), I18n.t("Вт"), I18n.t("Ср"), I18n.t("Чт"), I18n.t("Пт"), I18n.t("Сб"), I18n.t("Вс")]
                                delegate: Txt {
                                    id: wd
                                    required property string modelData
                                    required property int index
                                    Layout.fillWidth: true; Layout.preferredWidth: 40
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData
                                    caps: true
                                    color: index > 4 ? Theme.accent : Theme.dim
                                    transform: [
                                        Rotation { origin.x: wd.width / 2; origin.y: wd.height / 2; angle: (wd.visible && Settings.cfg.cookieBob) ? Settings.bobAngle * 0.4 : 0 },
                                        Translate { y: (wd.visible && Settings.cfg.cookieBob) ? Settings.bobY * 0.4 : 0 },
                                        Scale { origin.x: wd.width / 2; origin.y: wd.height / 2; xScale: (wd.visible && Settings.cfg.cookieTween) ? 1 + Settings.tweenS * 0.6 : 1; yScale: (wd.visible && Settings.cfg.cookieTween) ? 1 - Settings.tweenS * 0.5 : 1 }
                                    ]
                                    font.pixelSize: 11; font.weight: Font.Bold
                                }
                            }
                            Repeater {
                                model: 42
                                delegate: Item {
                                    id: cell
                                    required property int index
                                    readonly property var d: {
                                        const f = new Date(db.view.getFullYear(), db.view.getMonth(), 1)
                                        const off = (f.getDay() + 6) % 7
                                        return new Date(f.getFullYear(), f.getMonth(), 1 - off + index)
                                    }
                                    readonly property bool inMonth: d.getMonth() === db.view.getMonth()
                                    readonly property bool today: d.toDateString() === Clock.date.toDateString()
                                    Layout.fillWidth: true; Layout.fillHeight: true
                                    Layout.preferredWidth: 40; Layout.preferredHeight: 28
                                    Item {
                                        id: badge
                                        anchors.fill: parent
                                        // весь календарь двигается; сегодняшний день сильнее (цветок вместе с цифрой)
                                        readonly property bool fx: visible
                                            readonly property real amp: cell.today ? 0.7 : 0.4
                                        transform: [
                                            Rotation {
                                                origin.x: badge.width / 2; origin.y: badge.height / 2
                                                angle: (badge.fx && Settings.cfg.cookieBob) ? Settings.bobAngle * badge.amp : 0
                                            },
                                            Translate { y: (badge.fx && Settings.cfg.cookieBob) ? Settings.bobY * badge.amp : 0 },
                                            Scale {
                                                origin.x: badge.width / 2; origin.y: badge.height / 2
                                                xScale: (badge.fx && Settings.cfg.cookieTween) ? 1 + Settings.tweenS * 0.6 : 1
                                                yScale: (badge.fx && Settings.cfg.cookieTween) ? 1 - Settings.tweenS * 0.5 : 1
                                            }
                                        ]
                                        Cookie {
                                            anchors.centerIn: parent
                                            width: Math.min(34, parent.height + 6); height: width
                                            visible: cell.today
                                            color: Theme.accent
                                            lobes: 8
                                        }
                                        Txt {
                                            anchors.centerIn: parent
                                            text: cell.d.getDate()
                                            font.pixelSize: 12
                                            color: cell.today ? Theme.inkAccent : (cell.inMonth ? Theme.fg : Theme.faint)
                                            font.weight: cell.today ? Font.Black : Font.Medium
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ---- слайдеры ----
                Card {
                    order: 4
                    Layout.preferredWidth: Brightness.available ? 186 : 128
                    Layout.fillHeight: true
                    RowLayout {
                        anchors { fill: parent; margins: 14 }
                        spacing: 12
                        XSlider {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            value: Audio.vol
                            glyph: Audio.volGlyph
                            dimmed: Audio.muted
                            onMoved: v => Audio.setVol(v)
                            onIconClicked: Audio.toggleMute()
                        }
                        XSlider {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            value: Audio.micVol
                            glyph: Audio.micMuted ? "\uf131" : "\uf130"
                            dimmed: Audio.micMuted
                            onMoved: v => Audio.setMic(v)
                            onIconClicked: Audio.toggleMic()
                        }
                        XSlider {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            visible: Brightness.available
                            value: Brightness.value
                            glyph: "\uf185"
                            onMoved: v => Brightness.set(v)
                            onIconClicked: Brightness.set(1)
                        }
                    }
                }

                // ---- плеер ----
                Card {
                    order: 5
                    color: Theme.accentSoft
                    Layout.preferredWidth: 250
                    Layout.fillHeight: true
                    ColumnLayout {
                        anchors { fill: parent; margins: 14 }
                        spacing: 4
                        Item { Layout.fillHeight: true }
                        Art {
                            id: miniArt
                            sz: 108
                            Layout.alignment: Qt.AlignHCenter
                            FrameAnimation {
                                running: Media.playing && db.visible && db.tab === 0
                                onTriggered: miniArt.rotation = (miniArt.rotation + frameTime * 22) % 360
                            }
                        }
                        Txt {
                            text: Media.active && Media.title !== "" ? Media.title : I18n.t("Ничего не играет")
                            Layout.fillWidth: true; Layout.topMargin: 8
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                            color: Theme.inkAccentSoft
                            font.pixelSize: 14; font.weight: Font.Black
                        }
                        Txt {
                            text: Media.artist
                            visible: text !== ""
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                            color: Qt.alpha(Theme.inkAccentSoft, 0.7); font.pixelSize: 12
                        }
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 8
                            spacing: 6
                            Key { implicitWidth: 40; glyph: "\uf048"; bg: Theme.card; round: 14; onClicked: Media.prev() }
                            Key {
                                implicitWidth: Media.playing ? 84 : 60
                                glyph: Media.playing ? "\uf04c" : "\uf04b"
                                bg: Theme.accent; ink: Theme.inkAccent
                                round: Media.playing ? 14 : 22
                                iconSize: 18
                                onClicked: Media.toggle()
                            }
                            Key { implicitWidth: 40; glyph: "\uf051"; bg: Theme.card; round: 14; onClicked: Media.next() }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }
            }
        }

        // =================== МЕДИА ===================
        Card {
            id: mp
            color: Theme.accentSoft
            radius: 40
            opacity: StackLayout.isCurrentItem ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            transform: Translate { x: (1 - db.tab) * 60; Behavior on x { NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } } }

            readonly property bool live: db.shown && db.tab === 1
            property real pos: 0
            property real drag: -1                       // 0..1, пока тянем ползунок
            readonly property real progress: drag >= 0 ? drag : (Media.length > 0 ? Math.min(1, pos / Media.length) : 0)
            readonly property int line: {
                if (Lyrics.marking) return Lyrics.marks.length
                if (!Lyrics.synced) return -1
                let i = -1
                while (i + 1 < Lyrics.lines.length && Lyrics.lines[i + 1].t <= pos + 0.2) i++
                return i
            }
            function fmt(x) { const v = Math.max(0, Math.floor(x)); return Math.floor(v / 60) + ":" + String(v % 60).padStart(2, "0") }
            function sync() { pos = Media.position(); Lyrics.want(Media.artist, Media.title, Media.length) }
            Timer { interval: 250; repeat: true; triggeredOnStart: true; running: mp.live; onTriggered: mp.sync() }

            RowLayout {
                anchors { fill: parent; margins: 20 }
                spacing: 20

                // ---- плеер ----
                ColumnLayout {
                    Layout.preferredWidth: 360
                    Layout.maximumWidth: 360
                    Layout.fillHeight: true
                    spacing: 4
                    Item { Layout.fillHeight: true }
                    Art {
                        id: bigArt
                        sz: 108
                        lobes: 12
                        Layout.alignment: Qt.AlignHCenter
                        FrameAnimation {
                            running: Media.playing && mp.live
                            onTriggered: bigArt.rotation = (bigArt.rotation + frameTime * 15) % 360
                        }
                    }
                    Txt {
                        text: Media.active && Media.title !== "" ? Media.title : I18n.t("Ничего не играет")
                        Layout.fillWidth: true; Layout.topMargin: 8
                        elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter
                        color: Theme.inkAccentSoft
                        font.family: Theme.headFont; font.variableAxes: Theme.headAxes; font.capitalization: Theme.nothing ? Font.AllUppercase : Font.MixedCase; font.pixelSize: 22; font.weight: Font.Black
                    }
                    Txt {
                        text: Media.artist
                        Layout.fillWidth: true
                        elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter
                        color: Qt.alpha(Theme.inkAccentSoft, 0.75); font.pixelSize: 14
                    }

                    // ---- перемотка: клик или перетаскивание ----
                    Item {
                        Layout.fillWidth: true; Layout.topMargin: 8
                        implicitHeight: 28
                        WavyBar {
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                            value: mp.progress
                            rest: Qt.alpha(Theme.inkAccentSoft, 0.22)
                            moving: Media.playing && mp.live
                        }
                        Rectangle {
                            visible: Media.canSeek
                            x: 2 + (parent.width - 4) * mp.progress - width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: seekArea.pressed ? 4 : 6; height: seekArea.pressed || seekArea.containsMouse ? 28 : 22; radius: 3
                            color: Theme.accent
                            Behavior on height { NumberAnimation { duration: 150 } }
                        }
                        MouseArea {
                            id: seekArea
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: Media.canSeek
                            preventStealing: true
                            cursorShape: Qt.PointingHandCursor
                            function at(x) { return Math.max(0, Math.min(1, (x - 2) / (width - 4))) }
                            onPressed: e => mp.drag = at(e.x)
                            onPositionChanged: e => { if (pressed) mp.drag = at(e.x) }
                            onReleased: { if (mp.drag >= 0) { mp.pos = mp.drag * Media.length; Media.seek(mp.pos) } mp.drag = -1 }
                            onCanceled: mp.drag = -1
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Txt { text: mp.fmt(mp.drag >= 0 ? mp.drag * Media.length : mp.pos); color: Qt.alpha(Theme.inkAccentSoft, 0.75); font.pixelSize: 11 }
                        Item { Layout.fillWidth: true }
                        Txt { text: mp.fmt(Media.length); color: Qt.alpha(Theme.inkAccentSoft, 0.75); font.pixelSize: 11 }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 8
                        Key { implicitWidth: 52; implicitHeight: 52; glyph: "\uf048"; bg: Theme.card; round: 18; iconSize: 18; onClicked: Media.prev() }
                        Key {
                            implicitWidth: Media.playing ? 112 : 80
                            implicitHeight: 52
                            glyph: Media.playing ? "\uf04c" : "\uf04b"
                            bg: Theme.accent; ink: Theme.inkAccent
                            round: Media.playing ? 18 : 26
                            iconSize: 22
                            onClicked: Media.toggle()
                        }
                        Key { implicitWidth: 52; implicitHeight: 52; glyph: "\uf051"; bg: Theme.card; round: 18; iconSize: 18; onClicked: Media.next() }
                    }
                    RowLayout {
                        Layout.fillWidth: true; Layout.topMargin: 4
                        spacing: 10
                        Icon { glyph: Audio.volGlyph; color: Audio.muted ? Theme.faint : Theme.inkAccentSoft }
                        Slider { Layout.fillWidth: true; value: Audio.vol; onMoved: v => Audio.setVol(v) }
                    }
                    Item { Layout.fillHeight: true }
                }

                // ---- текст песни ----
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 28
                    color: Theme.card

                    ListView {
                        id: lyr
                        anchors { fill: parent; margins: 18; bottomMargin: tools.visible ? 62 : 18 }
                        clip: true
                        spacing: 12
                        visible: Lyrics.state === "ok"
                        model: Lyrics.lines
                        currentIndex: mp.line
                        boundsBehavior: Flickable.StopAtBounds
                        highlightRangeMode: Lyrics.synced || Lyrics.marking ? ListView.ApplyRange : ListView.NoHighlightRange
                        preferredHighlightBegin: height * 0.35
                        preferredHighlightEnd: height * 0.55
                        highlightMoveDuration: 420
                        highlightMoveVelocity: -1
                        onModelChanged: positionViewAtBeginning()
                        delegate: Text {
                            id: lyr
                            required property var modelData
                            required property int index
                            // «твинслоп» для текста (Fun → двигать весь текст)
                            readonly property bool fxOn: visible && Settings.cfg.cookieTweenText
                            transform: [
                                Rotation {
                                    origin.x: lyr.width / 2; origin.y: lyr.height / 2
                                    angle: (lyr.fxOn && Settings.cfg.cookieBob) ? Settings.bobAngle * 0.4 * Settings.cfg.cookieTextAmount : 0
                                },
                                Translate { y: (lyr.fxOn && Settings.cfg.cookieBob) ? Settings.bobY * Settings.cfg.cookieTextAmount : 0 },
                                Scale {
                                    origin.x: lyr.width / 2; origin.y: lyr.height / 2
                                    xScale: (lyr.fxOn && Settings.cfg.cookieTween) ? 1 + Settings.tweenS * 0.6 * Settings.cfg.cookieTextAmount : 1
                                    yScale: (lyr.fxOn && Settings.cfg.cookieTween) ? 1 - Settings.tweenS * 0.5 * Settings.cfg.cookieTextAmount : 1
                                }
                            ]
                            readonly property bool now: index === mp.line
                            width: ListView.view.width
                            text: modelData.text
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            font.family: Theme.font
                            font.pixelSize: now ? 24 : 20
                            font.weight: Font.Black
                            Behavior on font.pixelSize { NumberAnimation { duration: 220 } }
                            color: now ? Theme.accent : Theme.fg
                            opacity: (!Lyrics.synced && !Lyrics.marking) || now ? 1 : 0.38
                            Behavior on opacity { NumberAnimation { duration: 220 } }
                            Behavior on color { ColorAnimation { duration: 220 } }
                            MouseArea {
                                anchors.fill: parent
                                enabled: Lyrics.marking || (Lyrics.synced && Media.canSeek)
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (Lyrics.marking) Lyrics.tap(Media.position())
                                    else { mp.pos = modelData.t; Media.seek(modelData.t) }
                                }
                            }
                        }
                    }
                    // разметка таймингов, когда готовых нет
                    Row {
                        id: tools
                        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 12 }
                        spacing: 8
                        visible: Lyrics.state === "ok" && (!Lyrics.synced || Lyrics.custom || Lyrics.marking)

                        component Pill: Rectangle {
                            id: pill
                            property string label
                            property bool primary: false
                            signal clicked()
                            width: pt.implicitWidth + 36; height: 40
                            radius: pm.pressed ? 10 : 20
                            color: primary ? Theme.accent : Theme.track
                            Behavior on radius { NumberAnimation { duration: 250 } }
                            Txt { id: pt; anchors.centerIn: parent; text: pill.label; font.weight: Font.Bold; color: pill.primary ? Theme.inkAccent : Theme.fg }
                            MouseArea { id: pm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
                        }

                        Pill {
                            visible: !Lyrics.marking && !Lyrics.custom
                            label: I18n.t("Разметить тайминги"); primary: true
                            onClicked: { Media.seek(0); mp.pos = 0; if (!Media.playing) Media.toggle(); lyr.positionViewAtBeginning(); Lyrics.startMark() }
                        }
                        Pill {
                            visible: Lyrics.marking
                            label: I18n.t("Строка началась  ") + Lyrics.marks.length + "/" + Lyrics.lines.length; primary: true
                            onClicked: Lyrics.tap(Media.position())
                        }
                        Pill { visible: Lyrics.marking; label: I18n.t("Отмена"); onClicked: Lyrics.cancelMark() }
                        Pill { visible: Lyrics.custom && !Lyrics.marking; label: I18n.t("Сбросить разметку"); onClicked: Lyrics.resetMarks() }
                    }
                    Txt {
                        anchors.centerIn: parent
                        visible: Lyrics.state !== "ok"
                        color: Theme.dim
                        font.pixelSize: 14
                        text: Lyrics.state === "loading" ? I18n.t("Ищу текст...") : (Lyrics.state === "error" ? I18n.t("Не удалось загрузить текст") : I18n.t("Текст не найден"))
                    }
                }
            }
        }

        // =================== СИСТЕМА ===================
        GridLayout {
            opacity: StackLayout.isCurrentItem ? 1 : 0
            transform: Translate { x: (2 - db.tab) * 60; Behavior on x { NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } } }
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            columns: 2
            rowSpacing: 10
            columnSpacing: 10

            PerfCard {
                order: 0; glyph: "\uf2db"; label: I18n.t("Процессор"); value: Stats.cpu; extra: Stats.cpuTemp + "\u00b0C"
                color: Theme.accentContainer; ink: Theme.inkAccentContainer; lobes: 8
                live: db.shown && db.tab === 2
            }
            PerfCard {
                order: 1; glyph: "\uf390"; label: I18n.t("Видеокарта"); value: Stats.gpuUtil; extra: Stats.gpuTemp + "\u00b0C"
                color: Theme.accentContainer; ink: Theme.inkAccentContainer; lobes: 6
                live: db.shown && db.tab === 2
            }
            PerfCard {
                order: 2; glyph: "\uf538"; label: I18n.t("Память"); value: Stats.ram
                color: Theme.accentSoft; ink: Theme.inkAccentSoft; lobes: 12
                live: db.shown && db.tab === 2
            }
            PerfCard {
                order: 3; glyph: "\uf2db"; label: I18n.t("Видеопамять")
                value: Stats.vramTotal > 0 ? Stats.vramUsed * 100 / Stats.vramTotal : 0
                extra: Stats.vramTotal > 0 ? (Stats.vramUsed / 1024).toFixed(1) + " / " + (Stats.vramTotal / 1024).toFixed(0) + I18n.t(" ГБ") : ""
                lobes: 4
                live: db.shown && db.tab === 2
            }
        }
    }
}

