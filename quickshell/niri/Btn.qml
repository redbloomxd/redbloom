import QtQuick

Rectangle {
    id: b
    property string glyph
    property bool brand: false
    property color tint: Theme.fg
    property bool active: false
    property int size: 40
    property color base: "transparent"
    default property alias extra: slot.data
    signal clicked()
    signal rightClicked()
    signal scrolled(int dy)

    scale: Theme.nothing ? (ma.pressed ? 0.92 : 1) : (ma.pressed ? 0.84 : (ma.containsMouse ? 1.1 : 1))
    Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
    implicitWidth: size
    implicitHeight: size
    radius: Theme.nothing ? width / 2 : (ma.pressed ? width * 0.22 : (active ? width * 0.32 : width / 2))
    border.width: Theme.nothing && active ? 1 : 0
    border.color: Theme.fg
    Behavior on radius { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
    color: active ? Theme.accentSoft : (ma.containsMouse ? (base.a > 0 ? Qt.tint(base, Qt.alpha(Theme.fg, 0.12)) : Theme.hover) : base)
    Behavior on color { ColorAnimation { duration: 120 } }

    Icon { anchors.centerIn: parent; glyph: b.glyph; brand: b.brand; color: b.tint; size: 16 }
    Item { id: slot; anchors.fill: parent }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => {
            Ui.popY = b.mapToItem(null, 0, b.height / 2).y
            if (m.button === Qt.RightButton) b.rightClicked(); else b.clicked()
        }
        onWheel: w => b.scrolled(w.angleDelta.y)
    }
}
