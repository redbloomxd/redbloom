import QtQuick

// Фигура M3 Expressive: волнистый круг ("cookie")
Canvas {
    id: c
    property color color: Theme.accent
    property int lobes: 9
    property real depth: 0.07
    // глобальные «fun»-настройки формы
    readonly property int effLobes: Settings.cfg.cookieLobes > 0 ? Settings.cfg.cookieLobes : lobes
    readonly property real effDepth: depth * Settings.cfg.cookieWobble
    onEffLobesChanged: requestPaint()
    onEffDepthChanged: requestPaint()
    readonly property bool flat: Theme.nothing
    onFlatChanged: requestPaint()
    onColorChanged: requestPaint()
    onLobesChanged: requestPaint()
    onDepthChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    transform: Rotation {
        origin.x: c.width / 2; origin.y: c.height / 2
        angle: (c.visible && Settings.spinActive) ? Settings.spinAngle : 0   // скрытые не подписаны на угол
    }
    onPaint: {
        const g = getContext("2d")
        const cx = width / 2, cy = height / 2, r = Math.min(cx, cy)
        g.reset()
        g.beginPath()
        for (let i = 0; i <= 240; i++) {
            const a = i / 240 * Math.PI * 2
            const d = flat ? 0 : effDepth
            const k = r * (1 - d + d * Math.cos(effLobes * a))
            const x = cx + k * Math.cos(a), y = cy + k * Math.sin(a)
            i === 0 ? g.moveTo(x, y) : g.lineTo(x, y)
        }
        g.closePath()
        g.fillStyle = color
        g.fill()
    }
}
