import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

// Скриншот / запись экрана: тянешь рамку мышью прямо на экране, внизу панель
// с переключателем «Скриншот ⟷ Запись». Открывается по Print и кнопкой в баре.
Variants {
    model: Ui.capturing ? Quickshell.screens : []

    PanelWindow {
        id: pw
        required property var modelData
        screen: modelData
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        FocusScope {
            id: ui
            anchors.fill: parent
            focus: true
            opacity: 0
            Component.onCompleted: { forceActiveFocus(); opacity = 1 }
            Behavior on opacity { NumberAnimation { duration: 160 } }

            readonly property bool rec: Cap.rec
            readonly property color accentNow: rec ? Theme.danger : Theme.accent
            readonly property color veil: Qt.alpha("#000000", 0.5)
            readonly property var delays: [0, 3, 5, 10]

            property real sx: 0
            property real sy: 0
            property real ex: 0
            property real ey: 0
            property bool dragging: false
            property bool has: false
            readonly property rect sel: Qt.rect(Math.min(sx, ex), Math.min(sy, ey), Math.abs(ex - sx), Math.abs(ey - sy))

            function cycleDelay() {
                const i = delays.indexOf(Settings.cfg.capDelay)
                Settings.cfg.capDelay = delays[(i + 1) % delays.length]
            }

            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) Ui.capturing = false
                else if (Cap.recording) {
                    if (e.key === Qt.Key_Space || e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { Cap.stop(); Ui.capturing = false }
                }
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_S) Cap.capture("screen", pw.screen, null)
                else if (e.key === Qt.Key_W && !rec) Cap.capture("window", pw.screen, null)
                else if (e.key === Qt.Key_Tab || e.key === Qt.Key_M) Cap.toggleMode()
                else if (e.key === Qt.Key_D) cycleDelay()
                else if (e.key === Qt.Key_V) Settings.cfg.capAudio = !Settings.cfg.capAudio
            }

            // ---------- компоненты ----------

            // переключатель в стиле Material: иконка в ползунке (галочка / крестик)
            component M3Switch: Item {
                id: sw
                property bool checked: false
                signal flipped()
                implicitWidth: 64
                implicitHeight: 38
                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: sw.checked ? Theme.accent : Qt.alpha(Theme.fg, 0.06)
                    border.width: sw.checked ? 0 : 2
                    border.color: Theme.faint
                    Behavior on color { ColorAnimation { duration: 160 } }
                }
                Rectangle {
                    width: 28; height: 28; radius: 14
                    anchors.verticalCenter: parent.verticalCenter
                    x: sw.checked ? sw.width - width - 5 : 5
                    Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                    color: sw.checked ? Theme.inkAccent : Theme.faint
                    Behavior on color { ColorAnimation { duration: 160 } }
                    scale: swa.pressed ? 1.15 : 1
                    Behavior on scale { NumberAnimation { duration: 200 } }
                    Icon {
                        anchors.centerIn: parent
                        glyph: sw.checked ? "\uf00c" : "\uf00d"
                        size: 13
                        color: sw.checked ? Theme.accent : Theme.solid
                    }
                }
                MouseArea { id: swa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sw.flipped() }
            }

            // переключатель режима: камера ⟷ видеокамера, ползунок красится в красный в режиме записи
            component ModeSwitch: Item {
                id: ms
                property bool rec: false
                signal flipped()
                implicitWidth: 108
                implicitHeight: 48
                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Theme.accentSoft
                    border.width: 1
                    border.color: Qt.alpha(Theme.fg, 0.12)
                }
                Icon { x: 18; anchors.verticalCenter: parent.verticalCenter; glyph: "\uf030"; size: 16; color: Theme.dim }
                Icon { x: parent.width - width - 18; anchors.verticalCenter: parent.verticalCenter; glyph: "\uf03d"; size: 16; color: Theme.dim }
                Rectangle {
                    width: 54; height: 40; radius: 20
                    y: 4
                    x: ms.rec ? ms.width - width - 4 : 4
                    Behavior on x { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                    color: ms.rec ? Theme.danger : Theme.accent
                    Behavior on color { ColorAnimation { duration: 200 } }
                    scale: msa.pressed ? 0.94 : 1
                    Behavior on scale { NumberAnimation { duration: 200 } }
                    Icon {
                        anchors.centerIn: parent
                        glyph: ms.rec ? "\uf03d" : "\uf030"
                        size: 18
                        color: ms.rec ? Theme.solid : Theme.inkAccent
                    }
                }
                MouseArea { id: msa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ms.flipped() }
            }

            // кнопка панели: иконка + подпись
            component TBtn: Rectangle {
                id: tb
                property string glyph
                property string label
                signal clicked()
                implicitHeight: 44
                implicitWidth: tbr.implicitWidth + 30
                radius: 22
                color: tba.containsMouse && enabled ? Theme.hover : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                opacity: enabled ? 1 : 0.3
                scale: tba.pressed ? 0.94 : 1
                Behavior on scale { NumberAnimation { duration: 220 } }
                RowLayout {
                    id: tbr
                    anchors.centerIn: parent
                    spacing: 9
                    Icon { glyph: tb.glyph; size: 15; color: Theme.fg }
                    Txt { text: tb.label; font.pixelSize: 14 }
                }
                MouseArea { id: tba; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tb.clicked() }
            }

            // ---------- выделение области ----------
            Rectangle { anchors.fill: parent; color: ui.veil; visible: !Cap.recording && !ui.has }
            Rectangle { x: 0; y: 0; width: ui.width; height: ui.sel.y; color: ui.veil; visible: !Cap.recording && ui.has }
            Rectangle { x: 0; y: ui.sel.y + ui.sel.height; width: ui.width; height: ui.height - (ui.sel.y + ui.sel.height); color: ui.veil; visible: !Cap.recording && ui.has }
            Rectangle { x: 0; y: ui.sel.y; width: ui.sel.x; height: ui.sel.height; color: ui.veil; visible: !Cap.recording && ui.has }
            Rectangle { x: ui.sel.x + ui.sel.width; y: ui.sel.y; width: ui.width - (ui.sel.x + ui.sel.width); height: ui.sel.height; color: ui.veil; visible: !Cap.recording && ui.has }

            Rectangle {
                visible: !Cap.recording && ui.has
                x: ui.sel.x; y: ui.sel.y; width: ui.sel.width; height: ui.sel.height
                color: "transparent"
                border.color: ui.accentNow
                border.width: 2
                radius: 4
            }
            Rectangle {
                visible: !Cap.recording && ui.has && ui.sel.width > 60
                x: Math.min(ui.sel.x, ui.width - width - 6)
                y: ui.sel.y > 34 ? ui.sel.y - 30 : ui.sel.y + 6
                width: szl.implicitWidth + 18; height: 24; radius: 12
                color: ui.accentNow
                Txt { id: szl; anchors.centerIn: parent; color: ui.rec ? Theme.solid : Theme.inkAccent; font.pixelSize: 12
                      text: Math.round(ui.sel.width) + " × " + Math.round(ui.sel.height) }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Cap.recording ? Qt.ArrowCursor : Qt.CrossCursor
                onPressed: m => {
                    if (Cap.recording || m.button === Qt.RightButton) { Ui.capturing = false; return }
                    ui.sx = ui.ex = m.x
                    ui.sy = ui.ey = m.y
                    ui.dragging = true
                    ui.has = true
                }
                onPositionChanged: m => {
                    if (!ui.dragging) return
                    ui.ex = Math.max(0, Math.min(ui.width, m.x))
                    ui.ey = Math.max(0, Math.min(ui.height, m.y))
                }
                onReleased: m => {
                    if (!ui.dragging) return
                    ui.dragging = false
                    const s = ui.sel
                    if (s.width >= 24 && s.height >= 24)
                        Cap.capture("area", pw.screen, { x: Math.round(s.x), y: Math.round(s.y), w: Math.round(s.width), h: Math.round(s.height) })
                    else ui.has = false   // слишком мелко — выбрать заново
                }
            }

            // ---------- подсказка сверху ----------
            Rectangle {
                visible: !Cap.recording && !ui.dragging
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 56 }
                height: 44; radius: 22
                width: hint.implicitWidth + 44
                color: Theme.solid
                border.width: 1; border.color: Qt.alpha(Theme.fg, 0.1)
                Txt {
                    id: hint
                    anchors.centerIn: parent
                    font.pixelSize: 14
                    text: (ui.rec ? I18n.t("Выдели область для записи") : I18n.t("Выдели область для снимка")) + I18n.t("   ·   Enter — весь экран   ·   Esc — отмена")
                }
            }

            // ---------- нижняя панель ----------
            Rectangle {
                id: bar
                visible: !Cap.recording
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 56 }
                height: 76; radius: 38
                width: row.implicitWidth + 44
                color: Theme.solid
                border.width: 1; border.color: Qt.alpha(Theme.fg, 0.1)
                MouseArea { anchors.fill: parent }   // под панелью выделение не начинается

                RowLayout {
                    id: row
                    anchors.centerIn: parent
                    spacing: 14

                    Txt {
                        text: I18n.t("Скриншот"); font.pixelSize: 15
                        color: !ui.rec ? Theme.fg : Theme.dim
                        font.weight: !ui.rec ? Font.DemiBold : Font.Normal
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (ui.rec) Cap.toggleMode() }
                    }
                    ModeSwitch { rec: ui.rec; onFlipped: Cap.toggleMode() }
                    Txt {
                        text: I18n.t("Запись"); font.pixelSize: 15
                        color: ui.rec ? Theme.fg : Theme.dim
                        font.weight: ui.rec ? Font.DemiBold : Font.Normal
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (!ui.rec) Cap.toggleMode() }
                    }

                    Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 30; color: Qt.alpha(Theme.fg, 0.12) }

                    TBtn { glyph: "\uf065"; label: I18n.t("Весь экран"); onClicked: Cap.capture("screen", pw.screen, null) }
                    TBtn { glyph: "\uf2d0"; label: I18n.t("Окно"); enabled: !ui.rec; onClicked: Cap.capture("window", pw.screen, null) }

                    Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 30; color: Qt.alpha(Theme.fg, 0.12) }

                    TBtn {
                        glyph: "\uf017"
                        label: Settings.cfg.capDelay === 0 ? I18n.t("Без задержки") : Settings.cfg.capDelay + I18n.t(" с")
                        onClicked: ui.cycleDelay()
                    }
                    RowLayout {
                        visible: ui.rec
                        spacing: 10
                        Txt { text: I18n.t("Звук"); font.pixelSize: 14 }
                        M3Switch { checked: Settings.cfg.capAudio; onFlipped: Settings.cfg.capAudio = !Settings.cfg.capAudio }
                    }

                    Rectangle {
                        Layout.preferredWidth: 40; Layout.preferredHeight: 40; radius: 20
                        color: xa.containsMouse ? Theme.hover : "transparent"
                        Icon { anchors.centerIn: parent; glyph: "\uf00d"; size: 16; color: Theme.dim }
                        MouseArea { id: xa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Ui.capturing = false }
                    }
                }
            }

            // ---------- если запись уже идёт: только стоп ----------
            Rectangle {
                visible: Cap.recording
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 56 }
                height: 68; radius: 34
                width: rr.implicitWidth + 40
                color: Theme.solid
                border.width: 1; border.color: Qt.alpha(Theme.fg, 0.1)
                MouseArea { anchors.fill: parent }
                RowLayout {
                    id: rr
                    anchors.centerIn: parent
                    spacing: 16
                    Rectangle { Layout.preferredWidth: 12; Layout.preferredHeight: 12; radius: 6; color: Theme.danger }
                    Txt { text: Cap.fmt(Cap.elapsed); font.pixelSize: 24; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
                    TBtn { glyph: "\uf04d"; label: I18n.t("Остановить"); onClicked: { Cap.stop(); Ui.capturing = false } }
                }
            }
        }
    }
}
