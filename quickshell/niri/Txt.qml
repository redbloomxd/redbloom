import QtQuick

Text {
    // caps: true даёт для Nothing подпись капсом с разрядкой
    property bool caps: false
    readonly property bool up: Theme.nothing && caps
    font.family: Theme.font
    font.pixelSize: Theme.nothing ? 12 : 13
    font.weight: Theme.nothing ? Font.Normal : Font.Medium
    font.capitalization: up ? Font.AllUppercase : Font.MixedCase
    font.letterSpacing: up ? 1.2 : (Theme.nothing ? 0.2 : 0)
    color: Theme.fg
}
