import QtQuick

// Слайдер M3 Expressive: толстая дорожка и ручка-черта
Item {
    id: s
    property real value: 0
    signal moved(real v)
    implicitHeight: 44
    implicitWidth: 200
    property real v: Math.max(0, Math.min(1, value))
    Behavior on v { enabled: !ma.pressed; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    readonly property real pos: v * (width - 4)

    Rectangle {
        visible: !Theme.nothing
        y: 5; height: 34; radius: 13; topRightRadius: 4; bottomRightRadius: 4
        width: Math.max(0, s.pos - 5)
        color: Theme.accent
    }
    Rectangle {
        visible: !Theme.nothing
        y: 5; height: 34; radius: 13; topLeftRadius: 4; bottomLeftRadius: 4
        x: s.pos + 9
        width: Math.max(0, s.width - x)
        color: Theme.accentSoft
    }
    Repeater {
        model: Theme.nothing ? Math.floor(s.width / Theme.dotStep) : 0
        delegate: Rectangle {
            required property int index
            x: index * Theme.dotStep; y: s.height / 2 - 4
            width: 8; height: 8; radius: 4 * Theme.dotRound
            color: x + 4 < s.pos ? Theme.accent : Theme.track
        }
    }
    Rectangle {
        x: s.pos; height: parent.height; radius: 2
        width: ma.pressed ? 2 : 4
        color: Theme.nothing ? Theme.danger : Theme.accent
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function setFrom(mx) { s.moved(Math.max(0, Math.min(1, mx / s.width))) }
        onPressed: m => setFrom(m.x)
        onPositionChanged: m => { if (pressed) setFrom(m.x) }
    }
}
