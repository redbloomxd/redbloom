pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Скриншоты (grim + niri) и запись экрана (scripts/record.py).
// Режим «скриншот / запись» хранится в Settings.cfg.capMode, цель задаётся в CaptureMenu.
Singleton {
    id: root

    // ---------- состояние ----------
    property bool recording: false      // процесс записи жив (включая запуск)
    property bool live: false           // запись реально идёт
    property bool processing: false     // склейка мониторов после остановки
    property int elapsed: 0
    property double t0: 0
    property string file: ""
    property int countdown: 0           // обратный отсчёт перед снимком/записью
    readonly property bool busy: recording || countdown > 0
    readonly property bool rec: Settings.cfg.capMode === "rec"

    property var _pending: null
    property bool _saved: false
    property string _err: ""

    readonly property string home: Quickshell.env("HOME")

    function fmt(s) { return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0") }
    function toggleMode() { Settings.cfg.capMode = rec ? "shot" : "rec" }

    // ---------- отсчёт ----------
    // sec = 0 -> короткая пауза, чтобы оверлей успел исчезнуть и не попал в кадр
    function _later(sec, fn) {
        _pending = fn
        if (sec > 0) { countdown = sec; tick.restart() } else settle.restart()
    }
    function _fire() { const f = _pending; _pending = null; if (f) f() }
    function cancel() { tick.stop(); settle.stop(); _pending = null; countdown = 0 }
    Timer {
        id: tick
        interval: 1000; repeat: true
        onTriggered: { root.countdown--; if (root.countdown <= 0) { tick.stop(); root._fire() } }
    }
    Timer { id: settle; interval: 450; onTriggered: root._fire() }

    // ---------- главное действие ----------
    // kind: area | screen | window | all;  screen — ShellScreen; r = {x, y, w, h} (логические px экрана)
    function capture(kind, screen, r) {
        Ui.capturing = false
        const d = Settings.cfg.capDelay
        if (rec) {
            if (recording || kind === "window") return
            const crop = kind === "area" ? [r.x, r.y, r.w, r.h].join(",") : ""
            const out = kind === "all" ? "all" : screen.name
            _later(d, () => root._start(out, crop))
        } else {
            _later(d, () => root._shot(kind, screen, r))
        }
    }

    function _shot(kind, screen, r) {
        if (kind === "window") { Quickshell.execDetached(["niri", "msg", "action", "screenshot-window"]); return }
        const name = "Screenshot from " + Qt.formatDateTime(new Date(), "yyyy-MM-dd HH-mm-ss") + ".png"
        const f = home + "/Pictures/Screenshots/" + name
        const sel = kind === "area"
            ? ["-g", (screen.x + r.x) + "," + (screen.y + r.y) + " " + r.w + "x" + r.h]
            : (kind === "all" ? [] : ["-o", screen.name])   // без -o grim снимает все мониторы одной картинкой
        // сохранить, положить в буфер, показать уведомление
        const sh = "f=\"$1\"; shift; mkdir -p \"$(dirname \"$f\")\" && grim \"$@\" \"$f\" && wl-copy -t image/png < \"$f\" && notify-send -a \"" + I18n.t("Скриншот") + "\" -i \"$f\" \"" + I18n.t("Скриншот сохранён") + "\" \"$f\""
        Quickshell.execDetached(["sh", "-c", sh, "_", f].concat(sel))
    }

    // запись «всего экрана» на активном мониторе (для горячей клавиши без меню)
    function recordFocused() {
        Ui.capturing = false
        if (recording) return
        _later(Settings.cfg.capDelay, () => { foc.running = true })
    }

    function stop() {
        if (!recording || processing) return
        rec_.signal(2)          // SIGINT: скрипт корректно закрывает файл
        killer.restart()
    }

    function _start(out, crop) {
        const ts = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")
        file = home + "/Videos/Screencasts/Screencast_" + ts + ".mp4"
        const cmd = ["python3", Quickshell.shellPath("scripts/record.py"), out, file]
        if (crop) cmd.push("--crop", crop)
        if (Settings.cfg.capAudio) cmd.push("--audio")
        _saved = false; _err = ""; elapsed = 0; live = false; processing = false
        rec_.command = cmd
        recording = true
        rec_.running = true
    }

    function _line(l) {
        if (l.startsWith("started")) { live = true; t0 = Date.now() }
        else if (l === "processing") {
            processing = true; live = false
            killer.stop()       // склейка длинной записи занимает дольше 15 с
            Quickshell.execDetached(["notify-send", "-a", I18n.t("Запись экрана"), I18n.t("Склеиваю экраны…")])
        }
        else if (l.startsWith("saved ")) { file = l.slice(6).trim(); _saved = true }
        else if (l.startsWith("error ")) { _err = l.slice(6).trim() }
    }
    function _done() {
        killer.stop()
        const ok = _saved
        recording = false; live = false; processing = false
        if (ok) Quickshell.execDetached(["notify-send", "-a", I18n.t("Запись экрана"), "-i", "video-x-generic", I18n.t("Запись сохранена"), file])
        else Quickshell.execDetached(["notify-send", "-a", I18n.t("Запись экрана"), "-u", "critical", I18n.t("Запись не удалась"), _err || I18n.t("см. ~/.cache/niri-record.log")])
    }

    Process {
        id: rec_
        stdout: SplitParser { onRead: l => root._line(l) }
        onRunningChanged: if (!running) root._done()
    }
    // на случай, если скрипт завис при остановке
    Timer { id: killer; interval: 15000; onTriggered: rec_.running = false }
    Timer {
        interval: 500; repeat: true; running: root.live
        onTriggered: root.elapsed = Math.floor((Date.now() - root.t0) / 1000)
    }

    Process {
        id: foc
        command: ["niri", "msg", "--json", "focused-output"]
        stdout: StdioCollector {
            onStreamFinished: {
                let name = Quickshell.screens.length ? Quickshell.screens[0].name : ""
                try { name = JSON.parse(text).name || name } catch (e) {}
                root._start(name, "")
            }
        }
    }
}
