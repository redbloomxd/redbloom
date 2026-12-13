import QtQuick

Text {
    id: tx
    // caps: true даёт для Nothing подпись капсом с разрядкой
    property bool caps: false
    readonly property bool up: Theme.nothing && caps
    font.family: Theme.font
    font.pixelSize: Theme.nothing ? 12 : 13
    font.weight: Theme.nothing ? Font.Normal : Font.Medium
    font.capitalization: up ? Font.AllUppercase : Font.MixedCase
    font.letterSpacing: up ? 1.2 : (Theme.nothing ? 0.2 : 0)
    color: Theme.fg

    // «твинслоп» для текста: подпрыгивание, лёгкий наклон и растяжка на бит (включается в Fun)
    readonly property bool fxOn: visible && Settings.cfg.cookieTweenText
    transform: [
        Rotation {
            origin.x: tx.width / 2; origin.y: tx.height / 2
            angle: (tx.fxOn && Settings.cfg.cookieBob) ? Settings.bobAngle * 0.4 * Settings.cfg.cookieTextAmount : 0
        },
        Translate { y: (tx.fxOn && Settings.cfg.cookieBob) ? Settings.bobY * Settings.cfg.cookieTextAmount : 0 },
        Scale {
            origin.x: tx.width / 2; origin.y: tx.height / 2
            xScale: (tx.fxOn && Settings.cfg.cookieTween) ? 1 + Settings.tweenS * 0.6 * Settings.cfg.cookieTextAmount : 1
            yScale: (tx.fxOn && Settings.cfg.cookieTween) ? 1 - Settings.tweenS * 0.5 * Settings.cfg.cookieTextAmount : 1
        }
    ]
}
