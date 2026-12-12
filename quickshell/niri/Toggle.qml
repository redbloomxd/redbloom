import QtQuick

Rectangle {
    id: t
    property bool checked: false
    signal toggled(bool v)
    implicitWidth: 48
    implicitHeight: 28
    radius: 14
    color: Theme.nothing ? (checked ? Theme.fg : "transparent") : (checked ? Theme.accent : Theme.track)
    border.width: Theme.nothing ? 1 : (checked ? 0 : 2)
    border.color: Theme.nothing ? (checked ? Theme.fg : Theme.faint) : Theme.faint
    Behavior on color { ColorAnimation { duration: 160 } }
    Rectangle {
        width: Theme.nothing ? (ma.pressed ? 14 : 10) : (ma.pressed ? 24 : (t.checked ? 20 : 14))
        height: width; radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: (t.checked ? 34 : 14) - width / 2
        color: Theme.nothing ? (t.checked ? Theme.solid : Theme.dim) : (t.checked ? Theme.inkAccent : Theme.faint)
        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        Behavior on width { NumberAnimation { duration: 150 } }
        Text { anchors.centerIn: parent; text: "\u2713"; visible: t.checked && !Theme.nothing; color: Theme.accent; font.pixelSize: 12; font.weight: Font.Black }
    }
    MouseArea { id: ma; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: t.toggled(!t.checked) }
}
