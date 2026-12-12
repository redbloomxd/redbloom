import QtQuick

// Вертикальный слайдер-пилюля с иконкой снизу
Item {
    id: s
    property real value: 0
    property string glyph
    property bool dimmed: false
    property color tint: Theme.accent
    signal moved(real v)
    signal iconClicked()

    implicitWidth: 26

    Rectangle {
        id: track
        anchors { top: parent.top; bottom: iconBox.top; bottomMargin: 10; horizontalCenter: parent.horizontalCenter }
        width: 26
        radius: 9
        color: Theme.nothing ? "transparent" : Theme.accentSoft

        Grid {
            visible: Theme.nothing
            anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
            columns: 3; spacing: 4
            rotation: 180
            Repeater {
                model: Theme.nothing ? 3 * Math.max(0, Math.floor((track.height + 4) / 10)) : 0
                delegate: Rectangle {
                    required property int index
                    width: 6; height: 6; radius: 3
                    color: Math.floor(index / 3) < s.value * Math.floor((track.height + 4) / 10) - 0.5 ? (s.dimmed ? Theme.faint : Theme.fg) : Theme.track
                }
            }
        }

        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            visible: !Theme.nothing && s.value > 0.01
            height: Math.max(parent.width, parent.height * Math.max(0, Math.min(1, s.value)))
            radius: 9
            color: s.dimmed ? Theme.faint : s.tint
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function setFrom(my) { s.moved(Math.max(0, Math.min(1, 1 - my / height))) }
            onPressed: m => setFrom(m.y)
            onPositionChanged: m => { if (pressed) setFrom(m.y) }
            onWheel: w => s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }

    Item {
        id: iconBox
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
        width: 26; height: 22
        Icon {
            anchors.centerIn: parent
            glyph: s.glyph
            color: s.dimmed ? Theme.faint : Theme.fg
            size: 14
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: s.iconClicked()
        }
    }
}
