import QtQuick

// Матричный текст: каждый символ рисуется точками 5x7, как дисплей Nothing.
// Погашенные точки остаются тусклыми, двоеточие может мигать.
Canvas {
    id: c
    property string text: ""
    property real pixelSize: 40            // высота символов ~ 0.7 * pixelSize
    property color color: Theme.fg
    property color accent: color           // цвет двоеточия
    property color offColor: Theme.dotOff
    property bool showOff: Settings.cfg.dotOffVisible
    property bool colonOn: true
    property real padY: 0
    readonly property real cell: pixelSize * Settings.cfg.dotScale / 10

    readonly property var glyphs: ({
        "0": ["01110","10001","10011","10101","11001","10001","01110"],
        "1": ["00100","01100","00100","00100","00100","00100","01110"],
        "2": ["01110","10001","00001","00010","00100","01000","11111"],
        "3": ["11110","00001","00001","01110","00001","00001","11110"],
        "4": ["00010","00110","01010","10010","11111","00010","00010"],
        "5": ["11111","10000","11110","00001","00001","10001","01110"],
        "6": ["00110","01000","10000","11110","10001","10001","01110"],
        "7": ["11111","00001","00010","00100","01000","01000","01000"],
        "8": ["01110","10001","10001","01110","10001","10001","01110"],
        "9": ["01110","10001","10001","01111","00001","00010","01100"],
        ":": ["0","0","1","0","1","0","0"],
        ".": ["0","0","0","0","0","0","1"],
        "%": ["11001","11010","00010","00100","01000","01011","10011"],
        "\u00b0": ["010","101","010","000","000","000","000"],
        "-": ["00000","00000","00000","11111","00000","00000","00000"],
        "\u2014": ["00000","00000","00000","11111","00000","00000","00000"],
        " ": ["00","00","00","00","00","00","00"]
    })

    function glyph(ch) { return glyphs[ch] || glyphs[" "] }
    readonly property int cols: {
        let n = 0
        for (let i = 0; i < text.length; i++) n += glyph(text[i])[0].length + (i < text.length - 1 ? 1 : 0)
        return n
    }
    implicitWidth: Math.ceil(cols * cell)
    implicitHeight: Math.ceil(7 * cell + padY * 2)

    onTextChanged: requestPaint()
    onColorChanged: requestPaint()
    onAccentChanged: requestPaint()
    onOffColorChanged: requestPaint()
    onShowOffChanged: requestPaint()
    onColonOnChanged: requestPaint()
    onCellChanged: requestPaint()
    Connections { target: Settings.cfg; function onDotShapeChanged() { c.requestPaint() } }
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    Component.onCompleted: requestPaint()

    // «твинслоп» для текста: подпрыгивание, лёгкий наклон и растяжка на бит (включается в Fun)
    readonly property bool fxOn: visible && Settings.cfg.cookieTweenText
    transform: [
        Rotation {
            origin.x: c.width / 2; origin.y: c.height / 2
            angle: (c.fxOn && Settings.cfg.cookieBob) ? Settings.bobAngle * 0.4 * Settings.cfg.cookieTextAmount : 0
        },
        Translate { y: (c.fxOn && Settings.cfg.cookieBob) ? Settings.bobY * Settings.cfg.cookieTextAmount : 0 },
        Scale {
            origin.x: c.width / 2; origin.y: c.height / 2
            xScale: (c.fxOn && Settings.cfg.cookieTween) ? 1 + Settings.tweenS * 0.6 * Settings.cfg.cookieTextAmount : 1
            yScale: (c.fxOn && Settings.cfg.cookieTween) ? 1 - Settings.tweenS * 0.5 * Settings.cfg.cookieTextAmount : 1
        }
    ]

    onPaint: {
        const g = getContext("2d")
        g.reset()
        const r = cell * 0.4
        let x0 = 0
        for (let i = 0; i < text.length; i++) {
            const ch = text[i], rows = glyph(ch), w = rows[0].length
            for (let y = 0; y < 7; y++)
                for (let x = 0; x < w; x++) {
                    const on = rows[y][x] === "1" && !(ch === ":" && !colonOn)
                    if (!on && !showOff) continue
                    g.fillStyle = on ? (ch === ":" ? accent : color) : offColor
                    const px = (x0 + x + 0.5) * cell, py = padY + (y + 0.5) * cell, rr = on ? r : r * 0.7
                    if (Settings.cfg.dotShape === "square") g.fillRect(px - rr * 0.9, py - rr * 0.9, rr * 1.8, rr * 1.8)
                    else { g.beginPath(); g.arc(px, py, rr, 0, Math.PI * 2); g.fill() }
                }
            x0 += w + 1
        }
    }
}
