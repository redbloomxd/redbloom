import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// Выбор раскладки как в Gboard: долгое удержание Alt+Shift
Scope {
    id: root
    property bool shown: false
    property var names: []
    property int current: 0

    // короткое нажатие уже переключило раскладку, поэтому при удержании возвращаем назад
    function show(revert) {
        if (shown || query.running) return
        query.command = ["sh", "-c", (revert ? "niri msg action switch-layout prev; " : "") + "niri msg -j keyboard-layouts"]
        query.running = true
    }
    function pick(i) {
        Quickshell.execDetached(["niri", "msg", "action", "switch-layout", String(i)])
        shown = false
    }

    Process {
        id: query
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const l = JSON.parse(text)
                    root.names = l.names
                    root.current = l.current_idx
                    root.shown = true
                } catch (e) {}
            }
        }
    }

    Process {
        running: true
        command: ["python3", Quickshell.shellPath("scripts/althold.py")]
        stdout: SplitParser { onRead: line => { if (line === "hold") root.show(true) } }
    }

    IpcHandler {
        target: "layouts"
        function open(): void { root.show(false) }
        function close(): void { root.shown = false }
    }

    PanelWindow {
        visible: root.shown
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "#80000000"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: root.shown = false }

        Rectangle {
            anchors.centerIn: parent
            width: 380
            height: col.implicitHeight + 24
            radius: 32
            color: Theme.solid
            border.width: Theme.borderW
            border.color: Theme.border
            focus: true
            scale: root.shown ? 1 : Theme.popFrom
            Behavior on scale { NumberAnimation { duration: Theme.popMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }

            Keys.onEscapePressed: root.shown = false
            Keys.onUpPressed: root.current = (root.current + root.names.length - 1) % root.names.length
            Keys.onDownPressed: root.current = (root.current + 1) % root.names.length
            Keys.onReturnPressed: root.pick(root.current)

            MouseArea { anchors.fill: parent }  // клик по карточке не закрывает

            Column {
                id: col
                x: 12; y: 12
                width: parent.width - 24
                spacing: 4

                Item {
                    width: parent.width
                    height: 52
                    Txt { anchors.centerIn: parent; text: I18n.en ? "Change keyboard" : "Сменить клавиатуру"; font.pixelSize: 16; font.weight: Font.Bold }
                    Btn {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        size: 36
                        glyph: "\uf013"
                        onClicked: { root.shown = false; Ui.toggle("settings") }
                    }
                }

                Repeater {
                    model: root.names
                    delegate: Rectangle {
                        id: row
                        required property string modelData
                        required property int index
                        readonly property bool sel: index === root.current
                        readonly property string code: modelData.substring(0, 2).toUpperCase()
                        width: col.width
                        height: 64
                        radius: sel ? 32 : 20
                        color: sel ? Theme.accent : (ma.containsMouse ? Qt.tint(Theme.card, Theme.hover) : Theme.card)
                        Behavior on radius { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                        Behavior on color { ColorAnimation { duration: 140 } }

                        Txt {
                            x: 24
                            anchors.verticalCenter: parent.verticalCenter
                            text: row.code
                            color: row.sel ? Theme.inkAccent : Theme.fg
                            font.weight: Font.Black
                        }
                        Column {
                            x: 72
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Txt { text: row.code === "RU" ? "Русский" : row.modelData; color: row.sel ? Theme.inkAccent : Theme.fg; font.pixelSize: 15; font.weight: Font.Bold }
                            Txt { text: row.code === "RU" ? "ЙЦУКЕН" : "QWERTY"; color: row.sel ? Theme.inkAccent : Theme.dim; font.pixelSize: 11 }
                        }
                        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.pick(row.index) }
                    }
                }
            }
        }
    }
}
