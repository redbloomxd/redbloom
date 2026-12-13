import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: win
    readonly property bool shown: Ui.panel === "clipboard"
    visible: shown || box.opacity > 0.01
    implicitWidth: 560
    implicitHeight: box.height
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    BackgroundEffect.blurRegion: Region { width: win.shown && box.opacity > 0.99 ? box.width : 0; height: box.height; radius: box.radius }
    WlrLayershell.keyboardFocus: shown && !Ui.capturing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property string query: ""
    property int sel: 0

    readonly property var results: {
        const q = query.toLowerCase().trim()
        return Clipboard.history.filter(t => q === "" || (Clipboard.isImage(t) ? "картинка скриншот image" : t.toLowerCase()).includes(q))
    }
    onResultsChanged: if (sel >= results.length) sel = Math.max(0, results.length - 1)
    property bool entering: false            // анимация появления только при открытии, не при прокрутке
    Timer { id: enterDone; interval: 500; onTriggered: win.entering = false }
    onShownChanged: if (shown) { entering = true; enterDone.restart(); query = ""; input.text = ""; sel = 0; list.positionViewAtBeginning(); input.forceActiveFocus() }
    onSelChanged: list.positionViewAtIndex(sel, ListView.Contain)
    function move(d) { sel = Math.max(0, Math.min(results.length - 1, sel + d)) }

    function pick(i) {
        if (i >= 0 && i < results.length) { Clipboard.copy(results[i]); Ui.close() }
    }
    function preview(t) { return Clipboard.isImage(t) ? I18n.t("Картинка") : t.replace(/\s+/g, " ").trim() }

    Rectangle {
        id: box
        width: parent.width
        height: ccol.implicitHeight + 28
        radius: 24
        color: Theme.panelBg
        border.width: 1
        border.color: Theme.nothing ? "#3a3a3c" : Theme.glassBorder
        DotGrid { anchors.fill: parent; anchors.margins: 10 }

        opacity: win.shown ? 1 : 0
        scale: win.shown ? 1 : 0.95
        transformOrigin: Item.Center
        transform: Translate {
            y: win.shown ? 0 : 12
            Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale {
            NumberAnimation {
                duration: 240
                easing.type: win.shown ? Easing.OutBack : Easing.InCubic
                easing.overshoot: 1.1
            }
        }

        ColumnLayout {
            id: ccol
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 8

            // ---- заголовок ----
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 6
                spacing: 10
                Icon { glyph: "\uf328"; color: Theme.accent }
                Txt { text: I18n.t("Буфер обмена"); font.family: Theme.headFont; font.variableAxes: Theme.headAxes; font.capitalization: Theme.nothing ? Font.AllUppercase : Font.MixedCase; font.pixelSize: 22; font.weight: Font.Black; Layout.fillWidth: true }
                Txt { text: Clipboard.history.length > 0 ? Clipboard.history.length + I18n.t(" шт.") : ""; color: Theme.dim; font.pixelSize: 12 }
                Btn {
                    size: 28; glyph: "\uf1f8"; tint: Theme.danger
                    visible: Clipboard.history.length > 0
                    onClicked: Clipboard.clear()
                }
            }

            // ---- список (новые сверху) ----
            ListView {
                id: list
                Layout.fillWidth: true
                visible: win.results.length > 0
                // высота по содержимому, но не выше 440; дальше прокрутка
                Layout.preferredHeight: Math.min(440, win.results.reduce((h, t) => h + (Clipboard.isImage(t) ? 72 : 40) + spacing, -spacing))
                clip: true
                spacing: 8
                boundsBehavior: Flickable.StopAtBounds
                model: win.results.length

                Rectangle {          // полоска прокрутки
                    parent: list
                    visible: list.visibleArea.heightRatio < 1
                    anchors.right: parent.right
                    y: list.visibleArea.yPosition * list.height
                    width: 4; radius: 2
                    height: list.visibleArea.heightRatio * list.height
                    color: Theme.accent
                    opacity: 0.6
                }

                delegate: ListRow {
                    id: row
                    required property int index
                    readonly property string entry: win.results[index] || ""
                    width: list.width - 10
                    height: implicitHeight
                    implicitHeight: Clipboard.isImage(entry) ? 72 : 40
                    radius: 12
                    active: index === win.sel
                    onClicked: win.pick(index)
                    transform: Translate { id: shift }
                    SequentialAnimation {
                        id: rowIn
                        PropertyAction { target: row; property: "opacity"; value: 0 }
                        PropertyAction { target: shift; property: "x"; value: -40 }
                        PauseAnimation { duration: row.index * 35 }
                        ParallelAnimation {
                            NumberAnimation { target: row; property: "opacity"; to: 1; duration: 180 }
                            NumberAnimation { target: shift; property: "x"; to: 0; duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring }
                        }
                    }
                    Component.onCompleted: if (win.entering && index < 10) rowIn.restart()
                    HoverHandler { id: hh }
                    Icon { glyph: "\uf0c5"; color: row.active ? Theme.accent : Theme.dim }
                    Image {
                        visible: Clipboard.isImage(row.entry)
                        source: visible ? "file://" + Clipboard.imagePath(row.entry) : ""
                        Layout.preferredWidth: 100
                        Layout.preferredHeight: 60
                        sourceSize.width: 200
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }
                    Txt {
                        text: win.preview(row.entry)
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                    Btn {
                        size: 26; glyph: "\uf00d"; tint: Theme.dim
                        visible: hh.hovered || row.active
                        onClicked: Clipboard.remove(row.entry)
                    }
                }
            }

            Txt {
                visible: win.results.length === 0
                text: Clipboard.history.length === 0 ? I18n.t("Пока пусто. Скопируйте что-нибудь") : I18n.t("Ничего не найдено")
                color: Theme.dim
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8; Layout.bottomMargin: 8
            }

            // ---- поиск ----
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 56
                radius: 28
                color: Theme.accentContainer
                RowLayout {
                    anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                    spacing: 12
                    Icon { glyph: "\uf002"; color: Theme.inkAccentContainer }
                    TextInput {
                        id: input
                        // «твинслоп» для текста (Fun → двигать весь текст)
                        readonly property bool fxOn: visible && Settings.cfg.cookieTweenText
                        transform: [
                            Rotation {
                                origin.x: input.width / 2; origin.y: input.height / 2
                                angle: (input.fxOn && Settings.cfg.cookieBob) ? Settings.bobAngle * 0.4 * Settings.cfg.cookieTextAmount : 0
                            },
                            Translate { y: (input.fxOn && Settings.cfg.cookieBob) ? Settings.bobY * Settings.cfg.cookieTextAmount : 0 },
                            Scale {
                                origin.x: input.width / 2; origin.y: input.height / 2
                                xScale: (input.fxOn && Settings.cfg.cookieTween) ? 1 + Settings.tweenS * 0.6 * Settings.cfg.cookieTextAmount : 1
                                yScale: (input.fxOn && Settings.cfg.cookieTween) ? 1 - Settings.tweenS * 0.5 * Settings.cfg.cookieTextAmount : 1
                            }
                        ]
                        Layout.fillWidth: true
                        color: Theme.inkAccentContainer
                        font.family: Theme.font
                        font.pixelSize: 15
                        selectByMouse: true
                        onTextChanged: { win.query = text; win.sel = 0 }
                        Keys.onPressed: e => {
                            if (e.key === Qt.Key_Escape) { Ui.close(); e.accepted = true }
                            else if (e.key === Qt.Key_PageDown) { win.move(8); e.accepted = true }
                            else if (e.key === Qt.Key_PageUp) { win.move(-8); e.accepted = true }
                            else if (e.key === Qt.Key_Down) { win.sel = Math.min(win.results.length - 1, win.sel + 1); e.accepted = true }
                            else if (e.key === Qt.Key_Up) { win.sel = Math.max(0, win.sel - 1); e.accepted = true }
                            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { win.pick(win.sel); e.accepted = true }
                            else if (e.key === Qt.Key_Delete && (e.modifiers & Qt.ControlModifier)) {
                                if (win.sel < win.results.length) Clipboard.remove(win.results[win.sel])
                                e.accepted = true
                            }
                        }
                        Text {
                            visible: input.text === ""
                            text: I18n.t("Поиск по истории...")
                            color: Qt.alpha(Theme.inkAccentContainer, 0.65)
                            font: input.font
                        }
                    }
                    Txt { text: I18n.t("Ctrl+Del удалить"); color: Qt.alpha(Theme.inkAccentContainer, 0.55); font.pixelSize: 11 }
                }
            }
        }
    }
}
