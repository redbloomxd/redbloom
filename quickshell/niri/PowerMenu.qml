import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: win
    readonly property bool shown: Ui.panel === "power"
    visible: shown || dim.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown && !Ui.capturing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onShownChanged: if (shown) fs.forceActiveFocus()

    Rectangle {
        id: dim
        anchors.fill: parent
        color: Qt.alpha(Theme.solid, 0.9)
        opacity: win.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }

    function run(cmd) { Ui.close(); Quickshell.execDetached(cmd) }
    function sleep() { run(["systemctl", "suspend"]) }
    function reboot() { run(["systemctl", "reboot"]) }
    function poweroff() { run(["systemctl", "poweroff"]) }
    function logout() { run(["niri", "msg", "action", "quit", "--skip-confirmation"]) }

    MouseArea { anchors.fill: parent; onClicked: Ui.close() }

    FocusScope {
        id: fs
        anchors.fill: parent
        focus: true
        opacity: win.shown ? 1 : 0
        scale: win.shown ? 1 : 0.92
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on scale {
            NumberAnimation {
                duration: 260
                easing.type: win.shown ? Easing.OutBack : Easing.InCubic
                easing.overshoot: 1.1
            }
        }
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) Ui.close()
            else if (e.key === Qt.Key_S) win.sleep()
            else if (e.key === Qt.Key_R) win.reboot()
            else if (e.key === Qt.Key_P) win.poweroff()
            else if (e.key === Qt.Key_E || e.key === Qt.Key_L) win.logout()
        }

        component PBtn: Item {
            id: pb
            property string glyph
            property string label
            property string hint
            property bool danger: false
            signal fire()
            property color bg: Theme.accentContainer
            property color ink: Theme.inkAccentContainer
            property int lobes: 8
            property int order: 0
            opacity: win.shown ? 1 : 0
            Behavior on opacity { SequentialAnimation { PauseAnimation { duration: win.shown ? pb.order * 60 : 0 } NumberAnimation { duration: 180 } } }
            transform: Translate {
                y: win.shown ? 0 : 80
                Behavior on y { SequentialAnimation { PauseAnimation { duration: win.shown ? pb.order * 60 : 0 } NumberAnimation { duration: 480; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } } }
            }
            implicitWidth: 130
            implicitHeight: 170
            Item {
                id: circle
                anchors.horizontalCenter: parent.horizontalCenter
                width: 120; height: 120
                scale: pma.pressed ? 0.9 : (pma.containsMouse ? 1.14 : 1)
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                Cookie {
                    anchors.fill: parent
                    color: pb.bg
                    lobes: pb.lobes; depth: 0.08
                    rotation: pma.containsMouse ? 60 : 0
                    Behavior on rotation { NumberAnimation { duration: 700; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                }
                Icon { anchors.centerIn: parent; glyph: pb.glyph; size: 38; color: pb.ink }
            }
            Txt { text: pb.label; anchors.horizontalCenter: parent.horizontalCenter; anchors.top: circle.bottom; anchors.topMargin: 16; font.pixelSize: 15; font.weight: Font.DemiBold }
            Txt { text: pb.hint; anchors.horizontalCenter: parent.horizontalCenter; anchors.top: circle.bottom; anchors.topMargin: 38; color: Theme.dim; font.pixelSize: 12 }
            MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pb.fire() }
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 10

            Num { text: Qt.formatDateTime(Clock.date, Theme.hhmm); pixelSize: 128; color: Theme.accent; accent: Theme.danger; Layout.alignment: Qt.AlignHCenter }
            Txt { text: I18n.locale.toString(Clock.date, "dddd, d MMMM"); color: Theme.dim; font.pixelSize: 18; Layout.alignment: Qt.AlignHCenter; Layout.bottomMargin: 50 }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 30
                PBtn { order: 0; glyph: "\uf186"; label: I18n.t("Сон"); hint: "S"; onFire: win.sleep() }
                PBtn { order: 1; glyph: "\uf2f1"; label: I18n.t("Перезагрузка"); hint: "R"; bg: Theme.tertiaryContainer; ink: Theme.inkTertiaryContainer; lobes: 6; onFire: win.reboot() }
                PBtn { order: 2; glyph: "\uf011"; label: I18n.t("Выключить"); hint: "P"; bg: Theme.danger; ink: Theme.solid; lobes: 12; onFire: win.poweroff() }
                PBtn { order: 3; glyph: "\uf2f5"; label: I18n.t("Выйти"); hint: "E"; bg: Theme.accentSoft; ink: Theme.inkAccentSoft; lobes: 4; onFire: win.logout() }
            }

            Txt { text: I18n.t("Esc или клик мимо, чтобы отменить"); color: Theme.faint; font.pixelSize: 12; Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 30 }
        }
    }
}
