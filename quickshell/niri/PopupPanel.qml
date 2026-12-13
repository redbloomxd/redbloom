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
    readonly property bool side: Theme.vertical && edge === "right"
    anchors {
        left: win.side
        bottom: win.side
        right: !Theme.vertical && win.edge === "right"
        top: win.edge === "top" || (!Theme.vertical && win.edge === "right")
    }
    margins { left: Theme.barW + 6; bottom: Theme.frameW + 6; right: 8; top: Theme.vertical ? Theme.frameW + 6 : Theme.topH + 2 }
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
        transformOrigin: win.side ? Item.BottomLeft : (win.edge === "right" ? Item.TopRight : Item.Top)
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
