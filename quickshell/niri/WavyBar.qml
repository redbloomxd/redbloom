import QtQuick

Canvas {
    id: c
    property real value: 0
    property bool moving: false
    property real phase: 0
    property color active: Theme.accent
    property color rest: Theme.accentSoft
    readonly property bool dots: Theme.nothing
    implicitHeight: 18
    onValueChanged: requestPaint()
    onPhaseChanged: requestPaint()
    onActiveChanged: requestPaint()
    onDotsChanged: requestPaint()
    onWidthChanged: requestPaint()
    Connections { target: Theme; function onFgChanged() { c.requestPaint() } function onDotOffChanged() { c.requestPaint() } function onDangerChanged() { c.requestPaint() } function onDotStepChanged() { c.requestPaint() } }
    Connections { target: Settings.cfg; function onDotShapeChanged() { c.requestPaint() } }
    FrameAnimation { running: c.moving && c.visible && !c.dots; onTriggered: c.phase = (c.phase + frameTime * 6) % (Math.PI * 2) }
    onPaint: {
        const g = getContext("2d"), mid = height / 2
        g.reset()
        if (dots) {
            const step = Theme.dotStep - 2, n = Math.max(1, Math.floor((width - 4) / step))
            const on = Math.round(Math.max(0, Math.min(1, value)) * n)
            for (let i = 0; i < n; i++) {
                const head = i === on - 1
                g.fillStyle = head ? Theme.danger : (i < on ? Theme.fg : Theme.dotOff)
                const px = 2 + step / 2 + i * step, rr = head ? 3.4 : 2.2
                if (Settings.cfg.dotShape === "square") g.fillRect(px - rr, mid - rr, rr * 2, rr * 2)
                else { g.beginPath(); g.arc(px, mid, rr, 0, Math.PI * 2); g.fill() }
            }
            return
        }
        const end = 2 + (width - 4) * Math.max(0, Math.min(1, value))
        g.lineWidth = 4; g.lineCap = "round"
        g.strokeStyle = active; g.beginPath()
        for (let x = 2; x <= end; x += 2) {
            const y = mid + Math.sin(x / 6 - phase) * (moving ? 3.5 : 0)
            x === 2 ? g.moveTo(x, y) : g.lineTo(x, y)
        }
        g.stroke()
        if (end + 8 < width - 2) { g.strokeStyle = rest; g.beginPath(); g.moveTo(end + 8, mid); g.lineTo(width - 2, mid); g.stroke() }
    }
}
