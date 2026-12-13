import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: win
    property string name
    property string edge: "right"      // right | top | center
    property int pw: 360
    default property alias content: col.data

    readonly property bool shown: Ui.panel === name

    // окно живёт, пока играет анимация закрытия
    visible: shown || box.opacity > 0.01
    // edge "right" — у «хвоста» бара (там, где статистика), "top" — сверху по центру
    readonly property bool atEnd: edge === "right"
    anchors {
        left: win.atEnd && Theme.side === "left"
        right: win.atEnd && Theme.side !== "left"
        bottom: win.atEnd && Theme.side !== "top"
        top: win.edge === "top" || (win.atEnd && Theme.side === "top")
    }
    margins {
        left: Theme.insL + 6
        right: Theme.insR + (Theme.vertical ? 6 : 8)
        bottom: Theme.insB + (Theme.side === "bottom" ? 2 : 6)
        top: Theme.insT + (Theme.side === "top" ? 2 : 6)
    }
    implicitWidth: pw
    implicitHeight: box.height
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    BackgroundEffect.blurRegion: Region { width: win.shown && box.opacity > 0.99 ? box.width : 0; height: box.height; radius: box.radius }

    Rectangle {
        id: box
        width: parent.width
        height: col.implicitHeight + 32
        radius: Theme.radius + 4
        color: Theme.panelBg
        border.width: Theme.borderW
        border.color: Theme.nothing ? Theme.popBorder : Theme.border
        DotGrid { anchors.fill: parent; anchors.margins: 10 }

        opacity: win.shown ? 1 : 0
        scale: win.shown ? 1 : Theme.popFrom
        transformOrigin: win.edge !== "right" ? Item.Top : (Theme.side === "left" ? Item.BottomLeft : (Theme.side === "top" ? Item.TopRight : Item.BottomRight))
        transform: Translate {
            y: win.shown ? 0 : (Theme.nothing ? -10 : -28)
            Behavior on y { NumberAnimation { duration: Theme.popMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        }
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.popMs
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.spring
            }
        }

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 10
            opacity: win.shown ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 260 } }
            transform: Translate {
                y: win.shown ? 0 : (Theme.nothing ? -6 : -22)
                Behavior on y { NumberAnimation { duration: Theme.nothing ? 280 : 540; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
            }
        }
    }
}
