import QtQuick

// точечная сетка на фоне панелей: ярче к краям, в центре почти не видна
Canvas {
    id: c
    visible: Theme.nothing && Settings.cfg.dotGrid
    readonly property color ink: Theme.fg
    readonly property int step: Settings.cfg.gridStep
    readonly property real gain: Settings.cfg.gridAlpha
    onInkChanged: requestPaint()
    onStepChanged: requestPaint()
    onGainChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onVisibleChanged: requestPaint()
    onPaint: {
        const g = getContext("2d")
        g.reset()
        const cx = width / 2, cy = height / 2, maxD = Math.sqrt(cx * cx + cy * cy)
        const R = Math.round(ink.r * 255), G = Math.round(ink.g * 255), B = Math.round(ink.b * 255)
        const sq = Settings.cfg.dotShape === "square"
        const buckets = [[], [], [], [], []]
        const off = step / 2 + 1
        for (let x = off; x < width; x += step)
            for (let y = off; y < height; y += step) {
                const t = Math.min(1, Math.hypot(x - cx, y - cy) / maxD)
                buckets[Math.min(4, Math.floor(Math.pow(t, 1.5) * 5))].push(x, y)
            }
        for (let b = 0; b < 5; b++) {
            g.fillStyle = "rgba(" + R + "," + G + "," + B + "," + Math.min(1, (0.035 + b * 0.04) * gain).toFixed(3) + ")"
            const p = buckets[b]
            if (sq) { for (let i = 0; i < p.length; i += 2) g.fillRect(p[i] - 1.1, p[i + 1] - 1.1, 2.2, 2.2); continue }
            g.beginPath()
            for (let i = 0; i < p.length; i += 2) { g.moveTo(p[i] + 1.2, p[i + 1]); g.arc(p[i], p[i + 1], 1.2, 0, Math.PI * 2) }
            g.fill()
        }
    }
}
