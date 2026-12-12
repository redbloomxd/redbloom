import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: sb
    property string glyph
    property string label
    property string extra: ""
    property real value: 0
    readonly property real frac: Math.max(0, Math.min(100, value)) / 100
    Layout.fillWidth: true
    spacing: Theme.nothing ? 7 : 5
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Icon { glyph: sb.glyph; color: Theme.accent }
        Txt {
            text: sb.label; Layout.fillWidth: true
            font.capitalization: Theme.nothing ? Font.AllUppercase : Font.MixedCase
            font.pixelSize: Theme.nothing ? 11 : 13
            color: Theme.nothing ? Theme.dim : Theme.fg
        }
        Txt { text: sb.extra; color: Theme.dim; font.pixelSize: 12; visible: text !== "" }
        Txt {
            text: Math.round(sb.value) + "%"; Layout.preferredWidth: Theme.nothing ? 44 : 36
            horizontalAlignment: Text.AlignRight
            font.family: Theme.nothing ? Theme.headFont : Theme.font
            font.variableAxes: Theme.nothing ? Theme.headAxes : ({})
            font.pixelSize: Theme.nothing ? 18 : 13
            color: Theme.nothing && sb.value > 85 ? Theme.danger : Theme.fg
        }
    }
    Rectangle {
        visible: !Theme.nothing
        Layout.fillWidth: true
        implicitHeight: 6; radius: 3
        color: Theme.track
        Rectangle {
            width: parent.width * sb.frac
            height: parent.height; radius: 3
            color: Theme.accent
            Behavior on width { NumberAnimation { duration: 250 } }
        }
    }
    // Nothing: полоска из точек
    Row {
        id: dots
        visible: Theme.nothing
        Layout.fillWidth: true
        Layout.preferredHeight: 5
        spacing: 4
        readonly property int n: Math.max(1, Math.floor((width + 4) / 9))
        readonly property int on: Math.round(sb.frac * n)
        Repeater {
            model: Theme.nothing ? dots.n : 0
            delegate: Rectangle {
                required property int index
                width: 5; height: 5; radius: 2.5 * Theme.dotRound
                color: index < dots.on ? (sb.value > 85 ? Theme.danger : Theme.fg) : Theme.dotOff
                Behavior on color { ColorAnimation { duration: 120 } }
            }
        }
    }
}
