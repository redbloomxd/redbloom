import QtQuick
import QtQuick.Layouts

Rectangle {
    id: r
    default property alias content: rl.data
    property bool active: false
    signal clicked()
    Layout.fillWidth: true
    implicitHeight: 40
    scale: ma.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
    radius: Theme.nothing ? 14 : (active ? height / 2 : 12)
    border.width: Theme.nothing && active ? 1 : 0
    border.color: Theme.fg
    Behavior on radius { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 140 } }
    color: active ? Theme.accentSoft : (ma.containsMouse ? Theme.hover : "transparent")
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: r.clicked() }
    Rectangle {
        visible: Theme.nothing && r.active
        x: 3; anchors.verticalCenter: parent.verticalCenter
        width: 4; height: 4; radius: 2
        color: Theme.danger
    }
    RowLayout { id: rl; anchors { fill: parent; leftMargin: 10; rightMargin: 10 } spacing: 8 }
}
