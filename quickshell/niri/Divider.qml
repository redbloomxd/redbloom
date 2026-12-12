import QtQuick
import QtQuick.Layouts

Rectangle {
    id: d
    Layout.fillWidth: true
    implicitHeight: Theme.nothing ? 3 : 1
    color: Theme.nothing ? "transparent" : Theme.border

    // Nothing: линия из точек
    Repeater {
        model: Theme.nothing ? Math.floor(d.width / 6) : 0
        delegate: Rectangle {
            required property int index
            x: index * 6 + 1; y: 0.5
            width: 2; height: 2; radius: 1
            color: "#3a3a3c"
        }
    }
}
