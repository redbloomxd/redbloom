import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

// Настройки в стиле Material 3 Expressive
FloatingWindow {
    id: win
    visible: Ui.panel === "settings"
    title: I18n.t("Настройки")
    implicitWidth: 940
    implicitHeight: 660
    color: Theme.solid

    onVisibleChanged: {
        if (visible) { Wall.refresh(); Monitors.refresh() }
        else if (Ui.panel === "settings") Ui.close()
    }
    onClosed: if (Ui.panel === "settings") Ui.close()

    property int tab: 0

    readonly property var tabs: [
        { glyph: "\uf53f", label: I18n.t("Цвета и обои") },
        { glyph: "\uf0c9", label: I18n.t("Панель") },
        { glyph: "\uf1de", label: I18n.t("Внешний вид") },
        { glyph: "\uf1fc", label: I18n.t("Стиль") },
        { glyph: "\uf118", label: "Fun" },
        { glyph: "\uf108", label: I18n.t("Мониторы") }
    ]
    readonly property var mods: [
        [I18n.t("Воркспейсы"), "showWorkspaces"], [I18n.t("Название окна"), "showWindow"],
        [I18n.t("Медиаплеер"), "showMedia"], ["CPU / GPU / RAM", "showStats"],
        [I18n.t("Трей"), "showTray"], [I18n.t("Раскладка"), "showLayout"],
        [I18n.t("Сеть"), "showNetwork"], ["Bluetooth", "showBluetooth"],
        [I18n.t("Громкость"), "showVolume"], [I18n.t("Уведомления"), "showNotifs"],
        [I18n.t("Часы"), "showClock"], [I18n.t("Кнопка настроек"), "showSettings"],
        [I18n.t("Кнопка питания"), "showPower"], [I18n.t("Кнопка скриншота и записи"), "showCapture"]
    ]
    readonly property var variants: [
        ["tonalspot", I18n.t("Тональный")], ["vibrant", I18n.t("Яркий")], ["expressive", I18n.t("Экспрессия")],
        ["fidelity", I18n.t("Точный")], ["neutral", I18n.t("Нейтральный")], ["monochrome", I18n.t("Моно")],
        ["rainbow", I18n.t("Радуга")], ["fruitsalad", I18n.t("Фруктовый")]
    ]
    readonly property var nToggles: [
        [I18n.t("Матричные цифры"), "dotMatrix"], [I18n.t("Сетка точек на панелях"), "dotGrid"],
        [I18n.t("Мигающее двоеточие"), "clockBlink"], [I18n.t("Виджеты на рабочем столе"), "desktopWidgets"]
    ]
    readonly property var nAccents: ["#d71921", "#ffffff", "#ff6a00", "#f5d90a", "#34c759", "#0a84ff", "#bf5af2"]
    readonly property var accents: ["#c4b5fd", "#7fc8ff", "#f472b6", "#fb7185", "#fbbf24", "#4ade80", "#2dd4bf", "#e6e9ef"]

    // ---------- куски ----------

    // ряд чипов выбора для одного поля настроек
    component Opt: Flow {
        id: opt
        property var options: []
        property string key
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: opt.options
            delegate: Chip {
                required property var modelData
                label: modelData[0]
                on: Settings.cfg[opt.key] === modelData[1]
                onClicked: Settings.cfg[opt.key] = modelData[1]
            }
        }
    }
    // строка со слайдером: pos 0..1 -> moved(x)
    component Sld: Group {
        id: sl
        property string label
        property string shown
        property real pos: 0
        signal moved(real x)
        implicitHeight: 104
        ColumnLayout {
            anchors { fill: parent; margins: 18 }
            RowLayout {
                Layout.fillWidth: true
                Txt { text: sl.label; Layout.fillWidth: true; font.pixelSize: 14; font.weight: Font.Bold }
                Txt { text: sl.shown; color: Theme.accent; font.pixelSize: 15; font.weight: Font.Black }
            }
            Slider { Layout.fillWidth: true; value: sl.pos; onMoved: x => sl.moved(x) }
        }
    }
    // строка с переключателем
    component Tgl: Group {
        id: tg
        property string label
        property string key
        implicitHeight: 56
        RowLayout {
            anchors { fill: parent; leftMargin: 22; rightMargin: 16 }
            Txt { text: tg.label; Layout.fillWidth: true; font.pixelSize: 14; font.weight: Font.DemiBold }
            Toggle { checked: Settings.cfg[tg.key]; onToggled: v => Settings.cfg[tg.key] = v }
        }
    }
    // раздел как в настройках Android: строка в списке, по нажатию отдельный экран
    property string funSub: ""
    component Folder: ColumnLayout {
        id: fd
        property string title
        property string summary
        property string glyph
        property string name
        property bool first: false
        property bool last: false
        readonly property bool open: win.funSub === name
        default property alias content: body.data
        visible: win.funSub === "" || open
        Layout.fillWidth: true
        spacing: 12
        Group {
            visible: !fd.open
            first: fd.first; last: fd.last
            implicitHeight: 76
            RowLayout {
                anchors { fill: parent; leftMargin: 18; rightMargin: 22 }
                spacing: 16
                Item {
                    implicitWidth: 46; implicitHeight: 46
                    Cookie { fx: false; anchors.fill: parent; color: Theme.accentContainer; lobes: 9; depth: 0.07 }
                    Icon { anchors.centerIn: parent; glyph: fd.glyph; color: Theme.inkAccentContainer; size: 18 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Txt { text: fd.title; Layout.fillWidth: true; font.pixelSize: 16; font.weight: Font.Bold }
                    Txt { text: fd.summary; Layout.fillWidth: true; elide: Text.ElideRight; font.pixelSize: 12; color: Theme.dim }
                }
                Icon { glyph: "\uf054"; color: Theme.dim; size: 12 }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.funSub = fd.name }
        }
        RowLayout {
            visible: fd.open
            spacing: 12
            Rectangle {
                implicitWidth: 42; implicitHeight: 42; radius: 21
                color: Theme.card
                Icon { anchors.centerIn: parent; glyph: "\uf060"; color: Theme.accent; size: 16 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.funSub = "" }
            }
            Txt { text: fd.title; font.pixelSize: 22; font.weight: Font.Black }
        }
        ColumnLayout { id: body; visible: fd.open; Layout.fillWidth: true; spacing: 3 }
    }
    component Sec: ColumnLayout {
        Layout.fillWidth: true
        spacing: 3
    }

    readonly property var presetList: [
        ["Nothing", "classic"], ["Nothing White", "white"], ["Graphite", "graphite"],
        ["Minimal", "minimal"], ["Material", "material"]
    ]
    readonly property var styleDefaults: ({
        cardRadius: -1, borders: "auto", uiFont: "", animSpeed: 1.0, clock24: true,
        barSize: 56, frameThickness: 10, workspaceCount: 12, toastPos: "br", toastWidth: 360,
        nothingTone: "black", nothingAccent: "#d71921", dotShape: "round", dotScale: 1.0, dotOffVisible: true,
        dotSpacing: 11, gridStep: 12, gridAlpha: 1.0, dotMatrix: true, dotGrid: true, clockBlink: true,
        desktopWidgets: true, deskCorner: "tl", deskShape: "round", deskScale: 1.0, deskMargin: 40, tileOpacity: 1.0,
        deskClock: true, deskDial: true, deskWeather: true, deskStats: true, deskDate: true, deskCpu: true, deskGpu: true, deskRam: true
    })
    readonly property var funDefaults: ({
        spinning: false, spinSpeed: 1.0, spinMode: "spin", spinDir: 1, spinOnlyMusic: false, spinReact: false,
        cookieLobes: 0, cookieWobble: 1.0, cookieReact: false, cookieReactAmount: 1.0, cookieBob: false, cookieBobAmount: 1.0, cookieTween: false, cookieTweenAmount: 1.0, cookieTweenText: false, cookieTweenAll: false, cookieTextAmount: 1.0, cookiePhonk: false, iconScale: 1.0
    })
    function setAll(o) { for (const k in o) if (Settings.cfg[k] !== o[k]) Settings.cfg[k] = o[k] }
    function applyPreset(p) {
        setAll(styleDefaults)
        if (p === "material") { setAll({ uiTheme: "material" }); return }
        setAll({ uiTheme: "nothing" })
        if (p === "white") setAll({ nothingTone: "white" })
        else if (p === "graphite") setAll({ nothingTone: "graphite", nothingAccent: "#ff6a00" })
        else if (p === "minimal") setAll({ dotGrid: false, dotMatrix: false, borders: "on", cardRadius: 16, clockBlink: false })
    }
    component Spring: NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring }

    component Header: Txt {
        color: Theme.accent
        font.pixelSize: 14; font.weight: Font.Bold
        Layout.leftMargin: 12; Layout.topMargin: 12
    }

    // чип выбора: выбранный круглеет и красится
    component Chip: Rectangle {
        id: chip
        property string label
        property bool on: false
        signal clicked()
        implicitWidth: ct.implicitWidth + (on ? 52 : 36)
        implicitHeight: 44
        radius: cm.pressed ? 8 : (on ? 22 : 12)
        color: on ? Theme.accent : (cm.containsMouse ? Qt.tint(Theme.card, Theme.hover) : Theme.card)
        Behavior on radius { Spring {} }
        Behavior on implicitWidth { Spring {} }
        Behavior on color { ColorAnimation { duration: 150 } }
        Txt {
            id: ct
            anchors.centerIn: parent
            text: (chip.on ? "\u2713  " : "") + chip.label
            font.weight: Font.Bold
            color: chip.on ? Theme.inkAccent : Theme.fg
        }
        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.clicked() }
    }

    // строка сгруппированного списка
    component Group: Rectangle {
        property bool first: false
        property bool last: false
        Layout.fillWidth: true
        topLeftRadius: first ? 28 : 6; topRightRadius: first ? 28 : 6
        bottomLeftRadius: last ? 28 : 6; bottomRightRadius: last ? 28 : 6
        color: Theme.card
    }

    // вкладка въезжает снизу
    component Page: ColumnLayout {
        id: page
        property bool current: false
        visible: current
        spacing: 12
        opacity: current ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
        transform: Translate { y: page.current ? 0 : 50; Behavior on y { Spring {} } }
    }

    // перетаскивание окна за верхнюю полосу
    MouseArea {
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: 48
        onPressed: win.startSystemMove()
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        // ---------- боковое меню ----------
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 232
            radius: 36
            color: Theme.card

            ColumnLayout {
                anchors { fill: parent; margins: 14 }
                spacing: 8

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 10; Layout.bottomMargin: 14
                    implicitWidth: 76; implicitHeight: 76
                    Cookie {
                        anchors.fill: parent
                        color: Theme.tertiaryContainer
                        lobes: 9; depth: 0.09
                        rotation: win.tab * 80
                        Behavior on rotation { NumberAnimation { duration: 800; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                    }
                    Icon { anchors.centerIn: parent; glyph: "\uf013"; color: Theme.inkTertiaryContainer; size: 28 }
                }

                Repeater {
                    model: win.tabs
                    delegate: Rectangle {
                        id: nav
                        required property var modelData
                        required property int index
                        readonly property bool on: win.tab === index
                        Layout.fillWidth: true
                        implicitHeight: on ? 64 : 52
                        radius: nm.pressed ? 12 : (on ? 32 : 18)
                        color: on ? Theme.accent : (nm.containsMouse ? Theme.hover : "transparent")
                        Behavior on implicitHeight { Spring {} }
                        Behavior on radius { Spring {} }
                        Behavior on color { ColorAnimation { duration: 180 } }
                        Row {
                            anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
                            spacing: 12
                            Icon { glyph: nav.modelData.glyph; color: nav.on ? Theme.inkAccent : Theme.dim; size: 16 }
                            Txt { text: nav.modelData.label; color: nav.on ? Theme.inkAccent : Theme.fg; font.pixelSize: 14; font.weight: nav.on ? Font.Black : Font.Medium }
                        }
                        MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { win.tab = nav.index; fl.contentY = 0 } }
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }

        // ---------- содержимое ----------
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Txt {
                anchors { top: parent.top; left: parent.left; leftMargin: 12; topMargin: 8 }
                text: win.tabs[win.tab].label
                font.family: Theme.headFont; font.variableAxes: Theme.headAxes; font.capitalization: Theme.nothing ? Font.AllUppercase : Font.MixedCase; font.pixelSize: 40; font.weight: Font.Black
            }
            Btn {
                glyph: "\uf00d"; base: Theme.card
                anchors { top: parent.top; right: parent.right; margins: 10 }
                z: 5
                onClicked: Ui.close()
            }

            Flickable {
                id: fl
                anchors { fill: parent; topMargin: 76 }
                contentWidth: width
                contentHeight: pages.implicitHeight + 24
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: pages
                    width: fl.width

                    // ===== цвета и обои =====
                    Page {
                        current: win.tab === 0
                        Layout.fillWidth: true

                        // главная карточка Material You с образцами цветов
                        Header { text: "Язык / Language" }
                        Opt { key: "lang"; options: [["Русский", "ru"], ["English", "en"]] }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: hero.implicitHeight + 40
                            radius: 36
                            color: Theme.accentContainer
                            ColumnLayout {
                                id: hero
                                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
                                spacing: 14
                                RowLayout {
                                    Layout.fillWidth: true
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0
                                        Txt { text: "Material You"; color: Theme.inkAccentContainer; font.family: Theme.headFont; font.variableAxes: Theme.headAxes; font.capitalization: Theme.nothing ? Font.AllUppercase : Font.MixedCase; font.pixelSize: 24; font.weight: Font.Black }
                                        Txt { text: I18n.t("Цвета интерфейса подбираются из обоев"); color: Qt.alpha(Theme.inkAccentContainer, 0.75) }
                                    }
                                    Toggle { checked: Settings.cfg.dynamicColors; onToggled: v => Settings.cfg.dynamicColors = v }
                                }
                                Row {
                                    visible: Settings.cfg.dynamicColors
                                    spacing: 10
                                    Repeater {
                                        model: [Theme.c.primary, Theme.c.secondary, Theme.c.tertiary, Theme.c.tertiary_container, Theme.c.secondary_container, Theme.c.surface]
                                        delegate: Cookie {
                                            required property string modelData
                                            required property int index
                                            width: 56; height: 56
                                            color: modelData
                                            lobes: [8, 4, 12, 6, 9, 5][index]
                                        }
                                    }
                                }
                                Row {
                                    visible: !Settings.cfg.dynamicColors
                                    spacing: 10
                                    Repeater {
                                        model: win.accents
                                        delegate: Item {
                                            id: sw
                                            required property string modelData
                                            readonly property bool on: Settings.cfg.accent === modelData
                                            width: 48; height: 48
                                            scale: sm.pressed ? 0.85 : (sm.containsMouse ? 1.12 : 1)
                                            Behavior on scale { Spring {} }
                                            Cookie { anchors.fill: parent; color: sw.modelData; lobes: 8; depth: sw.on ? 0.1 : 0 }
                                            Txt { anchors.centerIn: parent; visible: sw.on; text: "\u2713"; color: "#14161c"; font.pixelSize: 18; font.weight: Font.Black }
                                            MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Settings.cfg.accent = sw.modelData }
                                        }
                                    }
                                }
                            }
                        }

                        Sec {
                            Tgl { first: true; last: true; label: I18n.t("Перезапускать приложения при смене цветов"); key: "autoRestartApps" }
                        }

                        Header { visible: Settings.cfg.dynamicColors; text: I18n.t("Стиль палитры") }
                        Flow {
                            visible: Settings.cfg.dynamicColors
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: win.variants
                                delegate: Chip {
                                    required property var modelData
                                    label: modelData[1]
                                    on: Settings.cfg.variant === modelData[0]
                                    onClicked: { Settings.cfg.variant = modelData[0]; Wall.recolor(modelData[0]) }
                                }
                            }
                        }

                        Header { text: I18n.t("Обои из папки Pictures") }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 10
                            Repeater {
                                model: Wall.images
                                delegate: Item {
                                    id: wp
                                    required property string modelData
                                    readonly property bool on: Settings.cfg.wallpaper === modelData
                                    width: 212; height: 128
                                    scale: wm.pressed ? 0.94 : (wm.containsMouse ? 1.03 : 1)
                                    Behavior on scale { Spring {} }
                                    ClippingRectangle {
                                        anchors.fill: parent
                                        radius: wp.on ? 40 : 20
                                        color: Theme.card
                                        border.width: wp.on ? 4 : 0
                                        border.color: Theme.accent
                                        Behavior on radius { Spring {} }
                                        Image {
                                            anchors.fill: parent
                                            source: "file://" + wp.modelData
                                            sourceSize.width: 424; sourceSize.height: 256
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                        }
                                    }
                                    Item {
                                        visible: wp.on
                                        anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
                                        width: 36; height: 36
                                        Cookie { anchors.fill: parent; color: Theme.accent; lobes: 8 }
                                        Txt { anchors.centerIn: parent; text: "\u2713"; color: Theme.inkAccent; font.pixelSize: 16; font.weight: Font.Black }
                                    }
                                    MouseArea { id: wm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Wall.apply(wp.modelData, Settings.cfg.variant) }
                                }
                            }
                        }
                    }

                    // ===== панель =====
                    Page {
                        current: win.tab === 1
                        Layout.fillWidth: true

                        Header { text: I18n.t("Стиль бара") }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            Repeater {
                                model: [["top", I18n.t("Сверху")], ["left", I18n.t("Слева")], ["frame", I18n.t("Рамка")]]
                                delegate: Rectangle {
                                    id: st
                                    required property var modelData
                                    readonly property bool on: Settings.cfg.barStyle === modelData[0]
                                    readonly property color ink: on ? Theme.inkAccent : Theme.fg
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    implicitHeight: 128
                                    radius: stm.pressed ? 14 : (on ? 44 : 20)
                                    color: on ? Theme.accent : Theme.card
                                    Behavior on radius { Spring {} }
                                    Behavior on color { ColorAnimation { duration: 180 } }
                                    // миниатюра расположения бара
                                    Rectangle {
                                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 20 }
                                        width: 92; height: 58; radius: 12
                                        color: "transparent"
                                        border.width: st.modelData[0] === "frame" ? 4 : 2
                                        border.color: Qt.alpha(st.ink, 0.6)
                                        Rectangle {
                                            readonly property string sd: st.modelData[0] === "frame" ? Settings.cfg.frameSide : st.modelData[0]
                                            readonly property bool v: sd === "left" || sd === "right"
                                            readonly property real mg: st.modelData[0] === "frame" ? 0 : 6
                                            x: sd === "right" ? parent.width - width - mg : mg
                                            y: sd === "bottom" ? parent.height - height - mg : mg
                                            width: v ? 12 : parent.width - 2 * mg
                                            height: v ? parent.height - 2 * mg : 9
                                            radius: v ? 6 : 4.5
                                            color: st.ink
                                            Behavior on x { Spring {} }
                                            Behavior on y { Spring {} }
                                        }
                                    }
                                    Txt { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 } text: st.modelData[1]; color: st.ink; font.pixelSize: 14; font.weight: Font.Black }
                                    MouseArea { id: stm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Settings.cfg.barStyle = st.modelData[0] }
                                }
                            }
                        }

                        Header { visible: Settings.cfg.barStyle === "frame"; text: I18n.t("Сторона бара") }
                        Opt {
                            visible: Settings.cfg.barStyle === "frame"
                            key: "frameSide"
                            options: [[I18n.t("Слева"), "left"], [I18n.t("Справа"), "right"], [I18n.t("Сверху"), "top"], [I18n.t("Снизу"), "bottom"]]
                        }

                        Header { text: I18n.t("Что показывать") }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3
                            Repeater {
                                model: win.mods
                                delegate: Group {
                                    required property var modelData
                                    required property int index
                                    first: index === 0
                                    last: index === win.mods.length - 1
                                    implicitHeight: 56
                                    RowLayout {
                                        anchors { fill: parent; leftMargin: 22; rightMargin: 16 }
                                        Txt { text: modelData[0]; Layout.fillWidth: true; font.pixelSize: 14; font.weight: Font.DemiBold }
                                        Toggle {
                                            checked: Settings.cfg[modelData[1]]
                                            onToggled: v => Settings.cfg[modelData[1]] = v
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ===== внешний вид =====
                    Page {
                        current: win.tab === 2
                        Layout.fillWidth: true

                        Header { text: I18n.t("Тема") }
                        Flow {
                            Layout.fillWidth: true
                            Layout.bottomMargin: 8
                            spacing: 6
                            Chip { label: "Material"; on: !Theme.nothing; onClicked: Settings.cfg.uiTheme = "material" }
                            Chip { label: "Nothing"; on: Theme.nothing; onClicked: Settings.cfg.uiTheme = "nothing" }
                        }

                        Group {
                            first: true
                            implicitHeight: 128
                            ColumnLayout {
                                anchors { fill: parent; margins: 20 }
                                RowLayout {
                                    Layout.fillWidth: true
                                    Txt { text: I18n.t("Непрозрачность панелей"); Layout.fillWidth: true; font.pixelSize: 15; font.weight: Font.Bold }
                                    Txt { text: Math.round(Settings.cfg.barOpacity * 100) + "%"; color: Theme.accent; font.family: Theme.headFont; font.variableAxes: Theme.headAxes; font.capitalization: Theme.nothing ? Font.AllUppercase : Font.MixedCase; font.pixelSize: 30; font.weight: Font.Black }
                                }
                                Slider {
                                    Layout.fillWidth: true
                                    value: (Settings.cfg.barOpacity - 0.5) / 0.5
                                    onMoved: v => Settings.cfg.barOpacity = Math.round((0.5 + v * 0.5) * 100) / 100
                                }
                            }
                        }
                        Group {
                            last: true
                            Layout.topMargin: -9
                            implicitHeight: 128
                            ColumnLayout {
                                anchors { fill: parent; margins: 20 }
                                RowLayout {
                                    Layout.fillWidth: true
                                    Txt { text: I18n.t("Скругление углов"); Layout.fillWidth: true; font.pixelSize: 15; font.weight: Font.Bold }
                                    Txt { text: Settings.cfg.barRadius + " px"; color: Theme.accent; font.family: Theme.headFont; font.variableAxes: Theme.headAxes; font.capitalization: Theme.nothing ? Font.AllUppercase : Font.MixedCase; font.pixelSize: 30; font.weight: Font.Black }
                                }
                                Slider {
                                    Layout.fillWidth: true
                                    value: (Settings.cfg.barRadius - 8) / 28
                                    onMoved: v => Settings.cfg.barRadius = Math.round(8 + v * 28)
                                }
                            }
                        }
                    }

                    // ===== стиль =====
                    Page {
                        current: win.tab === 3
                        Layout.fillWidth: true

                        Header { text: I18n.t("Пресеты") }
                        Flow {
                            Layout.fillWidth: true; spacing: 6
                            Repeater {
                                model: win.presetList
                                delegate: Chip {
                                    required property var modelData
                                    label: modelData[0]
                                    onClicked: win.applyPreset(modelData[1])
                                }
                            }
                            Chip { label: I18n.t("Сбросить стиль"); onClicked: win.setAll(win.styleDefaults) }
                        }

                        Header { text: I18n.t("Скругление карточек") }
                        Opt { key: "cardRadius"; options: [[I18n.t("Авто"), -1], [I18n.t("Острые"), 6], [I18n.t("Мягкие"), 16], [I18n.t("Круглые"), 28], [I18n.t("Макс"), 40]] }
                        Header { text: I18n.t("Рамки карточек") }
                        Opt { key: "borders"; options: [[I18n.t("Авто"), "auto"], [I18n.t("Включить"), "on"], [I18n.t("Выключить"), "off"]] }
                        Header { text: I18n.t("Шрифт интерфейса") }
                        Opt { key: "uiFont"; options: [[I18n.t("Авто"), ""], ["JetBrains Mono", "JetBrains Mono"], ["Inter", "Inter"], ["Handjet", "Handjet"]] }
                        Header { text: I18n.t("Формат часов") }
                        Opt { key: "clock24"; options: [[I18n.t("24 часа"), true], [I18n.t("12 часов"), false]] }

                        Header { text: I18n.t("Анимации") }
                        Sec {
                            Sld {
                                first: true; last: true
                                label: I18n.t("Скорость панелей и попапов"); shown: "\u00d7" + Settings.cfg.animSpeed.toFixed(1)
                                pos: (Settings.cfg.animSpeed - 0.5) / 1.5
                                onMoved: x => Settings.cfg.animSpeed = Math.round((0.5 + x * 1.5) * 10) / 10
                            }
                        }

                        Header { text: I18n.t("Бар") }
                        Sec {
                            Sld {
                                first: true
                                label: Theme.vertical ? I18n.t("Ширина бара") : I18n.t("Высота бара"); shown: Settings.cfg.barSize + " px"
                                pos: (Settings.cfg.barSize - 56) / 32
                                onMoved: x => Settings.cfg.barSize = Math.round(56 + x * 32)
                            }
                            Sld {
                                visible: Theme.framed
                                label: I18n.t("Толщина рамки"); shown: Settings.cfg.frameThickness + " px"
                                pos: Settings.cfg.frameThickness / 24
                                onMoved: x => Settings.cfg.frameThickness = Math.round(x * 24)
                            }
                            Sld {
                                last: true
                                label: I18n.t("Воркспейсов в баре"); shown: String(Settings.cfg.workspaceCount)
                                pos: (Settings.cfg.workspaceCount - 4) / 8
                                onMoved: x => Settings.cfg.workspaceCount = Math.round(4 + x * 8)
                            }
                        }

                        Header { text: I18n.t("Уведомления") }
                        Opt { key: "toastPos"; options: [[I18n.t("Внизу справа"), "br"], [I18n.t("Вверху справа"), "tr"], [I18n.t("Внизу слева"), "bl"], [I18n.t("Вверху слева"), "tl"]] }
                        Sec {
                            Sld {
                                first: true; last: true
                                label: I18n.t("Ширина уведомления"); shown: Settings.cfg.toastWidth + " px"
                                pos: (Settings.cfg.toastWidth - 280) / 180
                                onMoved: x => Settings.cfg.toastWidth = Math.round((280 + x * 180) / 10) * 10
                            }
                        }

                        // ================= только Nothing =================
                        Header { visible: Theme.nothing; text: I18n.t("Nothing: тон интерфейса") }
                        Opt { visible: Theme.nothing; key: "nothingTone"; options: [[I18n.t("Чёрный"), "black"], [I18n.t("Графит"), "graphite"], [I18n.t("Светлый"), "white"]] }

                        Header { visible: Theme.nothing; text: I18n.t("Nothing: акцент") }
                        Flow {
                            visible: Theme.nothing
                            Layout.fillWidth: true; Layout.leftMargin: 6; spacing: 10
                            Repeater {
                                model: win.nAccents
                                delegate: Rectangle {
                                    id: nsw
                                    required property string modelData
                                    readonly property bool on: Settings.cfg.nothingAccent === modelData
                                    width: 40; height: 40; radius: 20
                                    color: modelData
                                    border.width: on ? 3 : 1
                                    border.color: on ? Theme.fg : Theme.hairline
                                    scale: nsm.containsMouse ? 1.1 : 1
                                    Behavior on scale { NumberAnimation { duration: 120 } }
                                    MouseArea { id: nsm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Settings.cfg.nothingAccent = nsw.modelData }
                                }
                            }
                        }

                        Header { visible: Theme.nothing; text: I18n.t("Nothing: форма точек") }
                        Opt { visible: Theme.nothing; key: "dotShape"; options: [[I18n.t("Круглые"), "round"], [I18n.t("Квадратные"), "square"]] }
                        Sec {
                            visible: Theme.nothing
                            Sld {
                                first: true
                                label: I18n.t("Размер матричных цифр"); shown: "\u00d7" + Settings.cfg.dotScale.toFixed(2)
                                pos: (Settings.cfg.dotScale - 0.7) / 0.6
                                onMoved: x => Settings.cfg.dotScale = Math.round((0.7 + x * 0.6) * 20) / 20
                            }
                            Sld {
                                label: I18n.t("Шаг точек в слайдерах"); shown: Settings.cfg.dotSpacing + " px"
                                pos: (Settings.cfg.dotSpacing - 8) / 8
                                onMoved: x => Settings.cfg.dotSpacing = Math.round(8 + x * 8)
                            }
                            Sld {
                                label: I18n.t("Шаг сетки на панелях"); shown: Settings.cfg.gridStep + " px"
                                pos: (Settings.cfg.gridStep - 8) / 16
                                onMoved: x => Settings.cfg.gridStep = Math.round(8 + x * 16)
                            }
                            Sld {
                                label: I18n.t("Яркость сетки"); shown: "\u00d7" + Settings.cfg.gridAlpha.toFixed(1)
                                pos: (Settings.cfg.gridAlpha - 0.3) / 1.7
                                onMoved: x => Settings.cfg.gridAlpha = Math.round((0.3 + x * 1.7) * 10) / 10
                            }
                            Tgl { label: I18n.t("Матричные цифры"); key: "dotMatrix" }
                            Tgl { label: I18n.t("Тусклые погашенные точки"); key: "dotOffVisible" }
                            Tgl { label: I18n.t("Сетка точек на панелях"); key: "dotGrid" }
                            Tgl { last: true; label: I18n.t("Мигающее двоеточие"); key: "clockBlink" }
                        }

                        Header { visible: Theme.nothing; text: I18n.t("Nothing: рабочий стол") }
                        Sec {
                            visible: Theme.nothing
                            Tgl { first: true; last: true; label: I18n.t("Показывать виджеты"); key: "desktopWidgets" }
                        }
                        Opt { visible: Theme.nothing; key: "deskCorner"; options: [[I18n.t("Верх слева"), "tl"], [I18n.t("Верх справа"), "tr"], [I18n.t("Низ слева"), "bl"], [I18n.t("Низ справа"), "br"]] }
                        Opt { visible: Theme.nothing; key: "deskShape"; options: [[I18n.t("Круглые плитки"), "round"], [I18n.t("Квадратные плитки"), "square"]] }
                        Sec {
                            visible: Theme.nothing
                            Sld {
                                first: true
                                label: I18n.t("Масштаб виджетов"); shown: "\u00d7" + Settings.cfg.deskScale.toFixed(2)
                                pos: (Settings.cfg.deskScale - 0.6) / 0.8
                                onMoved: x => Settings.cfg.deskScale = Math.round((0.6 + x * 0.8) * 20) / 20
                            }
                            Sld {
                                label: I18n.t("Отступ от края"); shown: Settings.cfg.deskMargin + " px"
                                pos: (Settings.cfg.deskMargin - 8) / 112
                                onMoved: x => Settings.cfg.deskMargin = Math.round(8 + x * 112)
                            }
                            Sld {
                                last: true
                                label: I18n.t("Непрозрачность плиток"); shown: Math.round(Settings.cfg.tileOpacity * 100) + "%"
                                pos: (Settings.cfg.tileOpacity - 0.3) / 0.7
                                onMoved: x => Settings.cfg.tileOpacity = Math.round((0.3 + x * 0.7) * 20) / 20
                            }
                        }
                        Sec {
                            visible: Theme.nothing
                            Tgl { first: true; label: I18n.t("Большие часы"); key: "deskClock" }
                            Tgl { label: I18n.t("Циферблат"); key: "deskDial" }
                            Tgl { label: I18n.t("Погода"); key: "deskWeather" }
                            Tgl { label: I18n.t("Карточка нагрузки"); key: "deskStats" }
                            Tgl { label: I18n.t("Дата"); key: "deskDate" }
                            Tgl { label: "CPU"; key: "deskCpu" }
                            Tgl { label: "GPU"; key: "deskGpu" }
                            Tgl { last: true; label: "RAM"; key: "deskRam" }
                        }
                    }

                    // ===== мониторы =====
                    Page {
                        id: monPage
                        current: win.tab === 5
                        onCurrentChanged: if (current) Monitors.refresh()
                        Layout.fillWidth: true
                        readonly property var mon: Monitors.current
                        readonly property var log: mon ? mon.logical : null

                        // схема: мониторы можно перетаскивать, они прилипают друг к другу
                        Rectangle {
                            id: map
                            Layout.fillWidth: true
                            implicitHeight: 250
                            radius: 36
                            color: Theme.card
                            readonly property var on: Monitors.outputs.filter(o => o.logical)
                            readonly property real minX: on.length ? Math.min(...on.map(o => o.logical.x)) : 0
                            readonly property real minY: on.length ? Math.min(...on.map(o => o.logical.y)) : 0
                            readonly property real bw: on.length ? Math.max(...on.map(o => o.logical.x + o.logical.width)) - minX : 1
                            readonly property real bh: on.length ? Math.max(...on.map(o => o.logical.y + o.logical.height)) - minY : 1
                            readonly property real k: Math.min((width - 80) / bw, (height - 60) / bh)
                            readonly property real ox: (width - bw * k) / 2
                            readonly property real oy: (height - bh * k) / 2

                            function drop(name, px, py) {
                                const me = on.find(o => o.name === name).logical
                                const rest = on.filter(o => o.name !== name)
                                const x = (px - ox) / k + minX, y = (py - oy) / k + minY
                                const w = me.width, h = me.height
                                const near = (v, a, b) => Math.abs(v - a) < 120 ? a : (Math.abs(v - b) < 120 ? b : v)
                                let best = null, dist = Infinity
                                for (const other of rest) {
                                    const r = other.logical
                                    const cy = Math.max(r.y - h + 1, Math.min(r.y + r.height - 1, near(y, r.y, r.y + r.height - h)))
                                    const cx = Math.max(r.x - w + 1, Math.min(r.x + r.width - 1, near(x, r.x, r.x + r.width - w)))
                                    for (const c of [[r.x + r.width, cy], [r.x - w, cy], [cx, r.y + r.height], [cx, r.y - h]]) {
                                        const hit = rest.some(q => c[0] < q.logical.x + q.logical.width && c[0] + w > q.logical.x
                                                                && c[1] < q.logical.y + q.logical.height && c[1] + h > q.logical.y)
                                        const d = Math.hypot(c[0] - x, c[1] - y)
                                        if (!hit && d < dist) { dist = d; best = c }
                                    }
                                }
                                if (!best) { Monitors.refresh(); return }
                                Monitors.place(rest.map(o => ({ name: o.name, x: o.logical.x, y: o.logical.y }))
                                                   .concat([{ name: name, x: best[0], y: best[1] }]))
                            }

                            Repeater {
                                model: map.on
                                delegate: Rectangle {
                                    id: scr
                                    required property var modelData
                                    readonly property bool sel: Monitors.current && Monitors.current.name === modelData.name
                                    x: map.ox + (modelData.logical.x - map.minX) * map.k
                                    y: map.oy + (modelData.logical.y - map.minY) * map.k
                                    width: modelData.logical.width * map.k - 3
                                    height: modelData.logical.height * map.k - 3
                                    radius: 14
                                    z: sm.drag.active ? 2 : 1
                                    color: sel ? Theme.accent : Theme.accentContainer
                                    Column {
                                        anchors.centerIn: parent
                                        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: scr.modelData.name; font.weight: Font.Black; color: scr.sel ? Theme.inkAccent : Theme.inkAccentContainer }
                                        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: scr.modelData.logical.width + "×" + scr.modelData.logical.height; font.pixelSize: 11; color: scr.sel ? Theme.inkAccent : Theme.inkAccentContainer }
                                    }
                                    MouseArea {
                                        id: sm
                                        anchors.fill: parent
                                        cursorShape: Qt.SizeAllCursor
                                        drag.target: scr
                                        drag.threshold: 6
                                        preventStealing: true
                                        property bool moved: false
                                        onPressed: { moved = false; Monitors.selected = scr.modelData.name }
                                        onPositionChanged: if (drag.active) moved = true
                                        onReleased: if (moved) map.drop(scr.modelData.name, scr.x, scr.y)
                                    }
                                }
                            }
                        }

                        Flow {
                            Layout.fillWidth: true; spacing: 6
                            Repeater {
                                model: Monitors.outputs
                                delegate: Chip {
                                    required property var modelData
                                    label: modelData.name + (modelData.logical ? "" : " · " + I18n.t("выкл"))
                                    on: monPage.mon !== null && monPage.mon.name === modelData.name
                                    onClicked: Monitors.selected = modelData.name
                                }
                            }
                        }

                        Sec {
                            visible: monPage.mon !== null
                            Group {
                                first: true; last: true
                                implicitHeight: 64
                                RowLayout {
                                    anchors { fill: parent; leftMargin: 22; rightMargin: 16 }
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 0
                                        Txt { text: I18n.t("Включён"); font.pixelSize: 14; font.weight: Font.DemiBold }
                                        Txt {
                                            Layout.fillWidth: true; elide: Text.ElideRight; font.pixelSize: 12; color: Theme.dim
                                            text: !monPage.mon ? "" : (monPage.mon.make === "Unknown" ? I18n.t("Виртуальный (телефон или планшет)") : monPage.mon.make + " " + monPage.mon.model)
                                        }
                                    }
                                    Toggle { checked: monPage.log !== null; onToggled: v => Monitors.setOn(monPage.mon, v) }
                                }
                            }
                        }

                        Rectangle {
                            visible: Monitors.revertLeft > 0
                            Layout.fillWidth: true
                            implicitHeight: 64; radius: 24
                            color: Theme.tertiaryContainer
                            RowLayout {
                                anchors { fill: parent; leftMargin: 22; rightMargin: 10 }
                                spacing: 6
                                Txt { Layout.fillWidth: true; text: I18n.t("Оставить? Откат через ") + Monitors.revertLeft; color: Theme.inkTertiaryContainer; font.weight: Font.Bold }
                                Chip { label: I18n.t("Оставить"); onClicked: Monitors.keep() }
                                Chip { label: I18n.t("Вернуть"); onClicked: Monitors.revert() }
                            }
                        }

                        Header { visible: monPage.log !== null; text: I18n.t("Разрешение и частота") }
                        Flow {
                            visible: monPage.log !== null
                            Layout.fillWidth: true; spacing: 6
                            Repeater {
                                // у настоящих мониторов режимы из EDID, у виртуальных — проверенные пресеты
                                model: !monPage.mon ? [] : (monPage.mon.make === "Unknown"
                                    ? Object.keys(Monitors.presets).map(k => ({ width: +k.split("x")[0], height: +k.split("x")[1], refresh_rate: 60000, custom: true }))
                                    : monPage.mon.modes.filter(m => m.width >= 1280))
                                delegate: Chip {
                                    required property var modelData
                                    readonly property var cur: monPage.mon && monPage.mon.current_mode !== null ? monPage.mon.modes[monPage.mon.current_mode] : null
                                    label: modelData.width + "×" + modelData.height + (modelData.custom ? "" : " · " + Math.round(modelData.refresh_rate / 1000) + " Hz")
                                    on: cur !== null && cur.width === modelData.width && cur.height === modelData.height
                                        && (modelData.custom === true || cur.refresh_rate === modelData.refresh_rate)
                                    onClicked: if (!on) Monitors.setMode(monPage.mon, modelData, modelData.custom === true)
                                }
                            }
                        }

                        Header { visible: monPage.log !== null; text: I18n.t("Масштаб") }
                        Flow {
                            visible: monPage.log !== null
                            Layout.fillWidth: true; spacing: 6
                            Repeater {
                                model: [0.75, 1, 1.25, 1.5, 1.75, 2]
                                delegate: Chip {
                                    required property real modelData
                                    label: Math.round(modelData * 100) + "%"
                                    on: monPage.log !== null && Math.abs(monPage.log.scale - modelData) < 0.01
                                    onClicked: Monitors.setScale(monPage.mon, modelData)
                                }
                            }
                        }

                        Header { visible: monPage.log !== null; text: I18n.t("Поворот") }
                        Flow {
                            visible: monPage.log !== null
                            Layout.fillWidth: true; spacing: 6
                            Repeater {
                                model: [["0°", "normal"], ["90°", "90"], ["180°", "180"], ["270°", "270"]]
                                delegate: Chip {
                                    required property var modelData
                                    label: modelData[0]
                                    on: monPage.log !== null && monPage.log.transform.toLowerCase() === modelData[1]
                                    onClicked: Monitors.setTransform(monPage.mon, modelData[1])
                                }
                            }
                        }

                        Flow {
                            Layout.fillWidth: true; Layout.topMargin: 12; spacing: 6
                            Chip { label: I18n.t("Сохранить навсегда"); onClicked: { Monitors.keep(); Monitors.save() } }
                            Chip { label: I18n.t("Обновить список"); onClicked: Monitors.refresh() }
                        }
                        Txt { visible: Monitors.status !== ""; Layout.fillWidth: true; Layout.leftMargin: 12; wrapMode: Text.Wrap; color: Theme.dim; text: Monitors.status }
                    }

                    // ===== fun =====
                    Page {
                        current: win.tab === 4
                        Layout.fillWidth: true

                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 3
                            Folder {
                                title: I18n.t("Вращение"); name: "spin"; first: true; glyph: "\uf021"
                                summary: I18n.t("Скорость, режим и направление")
                                Sec {
                                    Tgl { first: true; label: I18n.t("Вращать всегда"); key: "spinning" }
                                    Tgl { label: I18n.t("Только когда играет музыка"); key: "spinOnlyMusic" }
                                    Tgl { label: I18n.t("Реагировать на звук и биты"); key: "spinReact" }
                                    Sld {
                                        last: true
                                        label: I18n.t("Скорость вращения"); shown: "\u00d7" + Settings.cfg.spinSpeed.toFixed(1)
                                        pos: (Settings.cfg.spinSpeed - 0.2) / 2.8
                                        onMoved: x => Settings.cfg.spinSpeed = Math.round((0.2 + x * 2.8) * 10) / 10
                                    }
                                }
                                Header { text: I18n.t("Режим") }
                                Opt { key: "spinMode"; options: [[I18n.t("Вращение"), "spin"], [I18n.t("Качание"), "sway"]] }
                                Header { text: I18n.t("Направление") }
                                Opt { key: "spinDir"; options: [[I18n.t("По часовой"), 1], [I18n.t("Против часовой"), -1]] }
                            }
                            Folder {
                                title: I18n.t("Печеньки"); name: "cookie"; glyph: "\uf564"
                                summary: I18n.t("Лепестки и глубина волн")
                                Sec {
                                    Sld {
                                        first: true
                                        label: I18n.t("Число лепестков"); shown: Settings.cfg.cookieLobes === 0 ? I18n.t("авто") : String(Settings.cfg.cookieLobes)
                                        pos: Settings.cfg.cookieLobes === 0 ? 0 : (Settings.cfg.cookieLobes - 2) / 14
                                        onMoved: x => { const v = Math.round(x * 14); Settings.cfg.cookieLobes = v === 0 ? 0 : v + 2 }
                                    }
                                    Sld {
                                        last: true
                                        label: I18n.t("Глубина волн"); shown: "\u00d7" + Settings.cfg.cookieWobble.toFixed(1)
                                        pos: Settings.cfg.cookieWobble / 3
                                        onMoved: x => Settings.cfg.cookieWobble = Math.round(x * 30) / 10
                                    }
                                }
                            }
                            Folder {
                                title: I18n.t("Под музыку"); name: "music"; glyph: "\uf001"
                                summary: I18n.t("Волны и качание под звук")
                                Sec {
                                    Tgl { first: true; label: I18n.t("Волны под звук и биты"); key: "cookieReact" }
                                    Sld {
                                        label: I18n.t("Сила волн под звук"); shown: "\u00d7" + Settings.cfg.cookieReactAmount.toFixed(1)
                                        pos: Settings.cfg.cookieReactAmount / 2
                                        onMoved: x => Settings.cfg.cookieReactAmount = Math.round(x * 20) / 10
                                    }
                                    Tgl { label: I18n.t("Качать головой под музыку"); key: "cookieBob" }
                                    Sld {
                                        last: true
                                        label: I18n.t("Сила качания"); shown: "\u00d7" + Settings.cfg.cookieBobAmount.toFixed(1)
                                        pos: Settings.cfg.cookieBobAmount / 3
                                        onMoved: x => Settings.cfg.cookieBobAmount = Math.round(x * 30) / 10
                                    }
                                }
                            }
                            Folder {
                                title: I18n.t("Твинслоп"); name: "tween"; glyph: "\uf0b2"
                                summary: I18n.t("Растяжка на бит и фонк-режим")
                                Sec {
                                    Tgl { first: true; label: I18n.t("Твинслоп (резиновая растяжка на бит)"); key: "cookieTween" }
                                    Sld {
                                        label: I18n.t("Сила растяжки"); shown: "\u00d7" + Settings.cfg.cookieTweenAmount.toFixed(1)
                                        pos: Settings.cfg.cookieTweenAmount / 3
                                        onMoved: x => Settings.cfg.cookieTweenAmount = Math.round(x * 30) / 10
                                    }
                                    Tgl { label: I18n.t("Твинслоп: двигать весь текст"); key: "cookieTweenText" }
                                    Sld {
                                        label: I18n.t("Сила эффекта на тексте"); shown: "\u00d7" + Settings.cfg.cookieTextAmount.toFixed(1)
                                        pos: Settings.cfg.cookieTextAmount / 2
                                        onMoved: x => Settings.cfg.cookieTextAmount = Math.round(x * 20) / 10
                                    }
                                    Tgl { label: I18n.t("Твинслоп: все иконки в лаунчере"); key: "cookieTweenAll" }
                                    Tgl { last: true; label: I18n.t("Фонк-режим (резкий удар на бит)"); key: "cookiePhonk" }
                                }
                            }
                            Folder {
                                title: I18n.t("Иконки"); name: "icons"; last: true; glyph: "\uf009"
                                summary: I18n.t("Размер иконок")
                                Sec {
                                    Sld {
                                        first: true; last: true
                                        label: I18n.t("Размер иконок"); shown: "\u00d7" + Settings.cfg.iconScale.toFixed(1)
                                        pos: (Settings.cfg.iconScale - 0.7) / 0.9
                                        onMoved: x => Settings.cfg.iconScale = Math.round((0.7 + x * 0.9) * 10) / 10
                                    }
                                }
                            }
                        }

                        Flow {
                            visible: win.funSub === ""
                            Layout.fillWidth: true; spacing: 6
                            Chip { label: I18n.t("Твинслоп-режим"); onClicked: win.setAll({ cookieBob: true, cookieBobAmount: 1.5, cookieReact: true, cookieReactAmount: 1.5, cookieTween: true, cookieTweenAmount: 1.0, cookieTweenText: true, cookieTweenAll: true }) }
                            Chip { label: I18n.t("Сбросить Fun"); onClicked: win.setAll(win.funDefaults) }
                        }
                    }
                }
            }
        }
    }
}
