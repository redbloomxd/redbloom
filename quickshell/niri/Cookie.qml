import QtQuick

// Фигура M3 Expressive: волнистый круг ("cookie")
Canvas {
    id: c
    property color color: Theme.accent
    property int lobes: 9
    property bool fx: true   // false: форма не реагирует на спин/звук/кивок (обложка двигается целиком снаружи)
    property real depth: 0.07
    // глобальные «fun»-настройки формы
    readonly property int effLobes: Settings.cfg.cookieLobes > 0 ? Settings.cfg.cookieLobes : lobes
    readonly property real baseDepth: depth * Settings.cfg.cookieWobble
    // под звук волны растут, но не глубже ~0.22, иначе в центре печеньки появляется дыра под иконкой
    readonly property real effDepth: Math.min(baseDepth + depth * (fx ? Settings.wobbleBoost : 0) * Settings.cfg.cookieReactAmount * 2.5, Math.max(baseDepth, 0.22))
    onEffLobesChanged: requestPaint()
    onEffDepthChanged: if (visible) requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    readonly property bool flat: Theme.nothing
    onFlatChanged: requestPaint()
    onColorChanged: requestPaint()
    onLobesChanged: requestPaint()
    onDepthChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    transform: [
        Rotation {
            origin.x: c.width / 2; origin.y: c.height / 2
            angle: (c.visible && c.fx && Settings.spinActive) ? Settings.spinAngle : 0   // скрытые не подписаны на угол
        },
        Rotation {
            origin.x: c.width / 2; origin.y: c.height / 2
            angle: (c.visible && c.fx && Settings.cfg.cookieBob) ? Settings.bobAngle : 0  // кивок под бит
        },
        Translate { y: (c.visible && c.fx && Settings.cfg.cookieBob) ? Settings.bobY : 0 },
        Scale {
            origin.x: c.width / 2; origin.y: c.height / 2
            xScale: (c.visible && c.fx && Settings.cfg.cookieTween) ? 1 + Settings.tweenS : 1
            yScale: (c.visible && c.fx && Settings.cfg.cookieTween) ? 1 - Settings.tweenS * 0.8 : 1
        }
    ]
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
