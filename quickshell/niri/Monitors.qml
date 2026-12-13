pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Мониторы: состояние из niri msg, изменения применяются сразу (временно),
// scripts/monitors.py записывает их в ~/.config/niri/monitors.kdl.
Singleton {
    id: root

    property var outputs: []
    property string selected: ""
    property string status: ""
    property int revertLeft: 0          // > 0: ждём подтверждения смены режима
    property var _revert: []
    property var _queue: []

    readonly property var current: outputs.find(o => o.name === selected) || outputs[0] || null
    // тайминги для «принудительных» портов без EDID (телефон / планшет)
    readonly property var presets: ({
        "1280x720": "74.25 1280 1390 1430 1650 720 725 730 750 +hsync +vsync",
        "1366x768": "72.00 1366 1380 1436 1500 768 769 772 800 +hsync +vsync",
        "1440x900": "88.75 1440 1488 1520 1600 900 903 909 926 +hsync -vsync",
        "1600x900": "97.50 1600 1648 1680 1760 900 903 908 926 +hsync -vsync"
    })

    function refresh() { list.running = true }

    function run(cmds) {
        _queue = _queue.concat(cmds)
        _next()
    }
    function _next() {
        if (act.running) return
        if (!_queue.length) { again.restart(); return }
        act.command = _queue[0]
        _queue = _queue.slice(1)
        act.running = true
    }
    function out(name, args) { return ["niri", "msg", "output", name].concat(args) }

    function modeText(m) { return m.width + "x" + m.height + "@" + (m.refresh_rate / 1000).toFixed(3) }
    function _modeCmd(o, m, custom) {
        const size = m.width + "x" + m.height
        if (custom && presets[size]) return out(o.name, ["modeline"].concat(presets[size].split(" ")))
        return out(o.name, ["mode", modeText(m)])
    }
    function setMode(o, m, custom) {
        if (o.current_mode !== null) _revert = _modeCmd(o, o.modes[o.current_mode], o.is_custom_mode)
        revertLeft = 12
        run([_modeCmd(o, m, custom)])
    }
    function keep() { revertLeft = 0; _revert = [] }
    function revert() {
        revertLeft = 0
        if (_revert.length) run([_revert])
        _revert = []
    }

    function setOn(o, on) {
        const others = outputs.filter(x => x.name !== o.name && x.logical && x.make !== "Unknown")
        if (!on && o.make !== "Unknown" && !others.length) { status = I18n.t("Нельзя выключить единственный настоящий монитор"); return }
        run([out(o.name, [on ? "on" : "off"])])
    }
    function setScale(o, s) { run([out(o.name, ["scale", String(s)])]) }
    function setTransform(o, t) { run([out(o.name, ["transform", t])]) }
    // list: [{name, x, y}]
    function place(list) {
        const mx = Math.min(...list.map(p => p.x)), my = Math.min(...list.map(p => p.y))
        run(list.map(p => out(p.name, ["position", "set", "--", String(Math.round(p.x - mx)), String(Math.round(p.y - my))])))
    }
    function save() { status = ""; saver.running = true }

    Process {
        id: list
        command: ["niri", "msg", "--json", "outputs"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    root.outputs = Object.values(d).filter(o => !o.name.startsWith("Virtual-")).sort((a, b) => a.name.localeCompare(b.name))
                } catch (e) { root.status = "niri msg: " + e }
            }
        }
    }
    Process {
        id: act
        stderr: StdioCollector { onStreamFinished: if (text.trim()) root.status = text.trim() }
        onRunningChanged: if (!running) root._next()
    }
    Process {
        id: saver
        command: ["python3", Quickshell.shellPath("scripts/monitors.py")]
        stdout: StdioCollector { onStreamFinished: root.status = text.trim() === "ok" ? I18n.t("Сохранено") : text.trim() }
    }
    Timer { id: again; interval: 600; onTriggered: root.refresh() }
    Timer {
        interval: 1000; repeat: true; running: root.revertLeft > 0
        onTriggered: { if (root.revertLeft === 1) root.revert(); else root.revertLeft-- }
    }
}
