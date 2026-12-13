import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects

// App drawer в стиле Android: поиск сверху, сетка значков
PanelWindow {
    id: win
    readonly property bool shown: Ui.panel === "launcher"
    visible: shown || box.opacity > 0.01
    implicitWidth: 640
    implicitHeight: 500
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown && !Ui.capturing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var results: {
        const q = input.text.toLowerCase().trim()
        return DesktopEntries.applications.values.filter(a => !a.noDisplay &&
            (q === "" || [a.name, a.genericName, (a.keywords || []).join(" ")].join(" ").toLowerCase().includes(q))
        ).sort((x, y) => (y.name.toLowerCase().startsWith(q) - x.name.toLowerCase().startsWith(q)) || x.name.localeCompare(y.name))
    }
    onShownChanged: if (shown) { input.text = ""; grid.currentIndex = 0; grid.positionViewAtBeginning(); input.forceActiveFocus() }
    function launch(i) { if (i >= 0 && i < results.length) { results[i].execute(); Ui.close() } }

    Rectangle {
        id: box
        anchors.fill: parent
        radius: Theme.cardR
        color: Theme.solid
        border.width: Theme.borderW
        border.color: Theme.border
        opacity: win.shown ? 1 : 0
        scale: win.shown ? 1 : (Theme.nothing ? 0.97 : 0.92)
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }

        Rectangle {
            id: search
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 20 }
            height: 64; radius: 32
            color: Theme.accentContainer
            Icon { id: lens; x: 24; anchors.verticalCenter: parent.verticalCenter; glyph: "\uf002"; size: 20; color: Theme.inkAccentContainer }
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
                anchors { left: lens.right; right: parent.right; leftMargin: 18; rightMargin: 22; verticalCenter: parent.verticalCenter }
                color: Theme.inkAccentContainer
                font.family: Theme.font
                font.pixelSize: 18
                font.weight: Font.Bold
                clip: true
                onTextChanged: grid.currentIndex = 0
                Keys.onPressed: e => {
                    e.accepted = true
                    if (e.key === Qt.Key_Escape) Ui.close()
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.launch(grid.currentIndex)
                    else if (e.key === Qt.Key_Down) grid.moveCurrentIndexDown()
                    else if (e.key === Qt.Key_Up) grid.moveCurrentIndexUp()
                    else if (e.key === Qt.Key_Tab) grid.moveCurrentIndexRight()
                    else if (e.key === Qt.Key_Backtab) grid.moveCurrentIndexLeft()
                    else e.accepted = false
                }
                Text { visible: input.text === ""; text: I18n.t("Поиск приложений"); color: Qt.alpha(Theme.inkAccentContainer, 0.65); font: input.font }
            }
        }

        GridView {
            id: grid
            anchors { top: search.bottom; bottom: parent.bottom; left: parent.left; right: parent.right; margins: 20; topMargin: 12 }
            cellWidth: width / 5
            cellHeight: 120
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: win.results
            delegate: Item {
                id: cell
                required property var modelData
                required property int index
                readonly property bool current: GridView.isCurrentItem
                width: grid.cellWidth; height: grid.cellHeight
                SequentialAnimation {
                    id: popIn
                    PropertyAction { target: cell; property: "opacity"; value: 0 }
                    PropertyAction { target: cell; property: "scale"; value: 0.5 }
                    PauseAnimation { duration: Math.min(cell.index, 20) * 18 }
                    ParallelAnimation {
                        NumberAnimation { target: cell; property: "opacity"; to: 1; duration: 160 }
                        NumberAnimation { target: cell; property: "scale"; to: 1; duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring }
                    }
                }
                Component.onCompleted: popIn.restart()
                Connections { target: win; function onShownChanged() { if (win.shown) popIn.restart() } }
                Rectangle {
                    anchors { fill: parent; margins: 4 }
                    radius: 24
                    color: cell.current ? Theme.accentSoft : (ma.containsMouse ? Theme.hover : "transparent")
                    Behavior on color { ColorAnimation { duration: 160 } }
                }
                Rectangle {
                    id: plate
                    width: 60; height: 60; radius: cell.current ? 20 : 30
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 14
                    scale: ma.pressed ? 0.86 : (cell.current || ma.containsMouse ? 1.1 : 1)
                    Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                    color: cell.current ? "transparent" : Theme.track
                    Behavior on radius { NumberAnimation { duration: 250 } }
                    Cookie {
                        anchors.centerIn: parent
                        width: 72; height: 72
                        visible: cell.current
                        color: Theme.accent
                        lobes: 9
                        NumberAnimation on rotation { from: 0; to: 360; duration: 12000; loops: Animation.Infinite; running: cell.current && win.shown }
                    }
                    Image {
                        anchors.centerIn: parent
                        width: 40; height: 40
                        sourceSize.width: 40; sourceSize.height: 40
                        layer.enabled: Theme.nothing
                        layer.effect: MultiEffect { saturation: -1; contrast: 0.15 }
                        source: Quickshell.iconPath(cell.modelData.icon, "application-x-executable")
                        // те же эффекты Fun, что у иконок и печенек: кивок, подпрыгивание, резиновая растяжка
                        transform: [
                            Rotation {
                                origin.x: 20; origin.y: 20
                                angle: ((cell.current || Settings.cfg.cookieTweenAll) && Settings.cfg.cookieBob) ? Settings.bobAngle : 0
                            },
                            Translate { y: ((cell.current || Settings.cfg.cookieTweenAll) && Settings.cfg.cookieBob) ? Settings.bobY : 0 },
                            Scale {
                                origin.x: 20; origin.y: 20
                                xScale: ((cell.current || Settings.cfg.cookieTweenAll) && Settings.cfg.cookieTween) ? 1 + Settings.tweenS : 1
                                yScale: ((cell.current || Settings.cfg.cookieTweenAll) && Settings.cfg.cookieTween) ? 1 - Settings.tweenS * 0.8 : 1
                            }
                        ]
                    }
                }
                Txt {
                    anchors { top: plate.bottom; topMargin: 10; left: parent.left; right: parent.right; margins: 10 }
                    text: cell.modelData.name
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: 12
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.launch(cell.index) }
            }
        }
        Txt { anchors.centerIn: grid; visible: win.results.length === 0; text: I18n.t("Ничего не найдено"); color: Theme.dim }
    }
}
