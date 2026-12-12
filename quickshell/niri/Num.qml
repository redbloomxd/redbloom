import QtQuick

// Крупные цифры: в Nothing матрица из точек, в Material обычный шрифт
Item {
    id: n
    property string text: ""
    property real pixelSize: 40
    property color color: Theme.fg
    property color accent: color
    property bool colonOn: true
    property bool showOff: true
    implicitWidth: Theme.matrix ? dots.implicitWidth : plain.implicitWidth
    implicitHeight: Theme.matrix ? dots.implicitHeight : plain.implicitHeight

    DotText {
        id: dots
        visible: Theme.matrix
        text: n.text; pixelSize: n.pixelSize
        color: n.color; accent: n.accent; colonOn: n.colonOn; showOff: n.showOff
    }
    Txt {
        id: plain
        visible: !Theme.matrix
        text: n.text; color: n.color
        font.family: Theme.headFont
        font.pixelSize: n.pixelSize; font.weight: Font.Black
    }
}
