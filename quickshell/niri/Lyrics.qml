pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Текст песни с lrclib.net (без ключа). Название и исполнитель уходят на этот сервис.
Singleton {
    id: root
    property var lines: []          // [{ t: секунды или -1, text }]
    property bool synced: false
    property string state: "none"   // loading | ok | none | error

    property string key: ""
    property string artist: ""
    property string title: ""
    property real length: 0
    property var cache: ({})
    property bool cleaned: false
    property string reqKey: ""

    // ручная разметка: свои тайминги хранятся на диске
    property bool marking: false
    property var marks: []
    property bool custom: false

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/qs-lyrics/marks.json"
        blockLoading: true
        printErrors: false
    }
    function saved() { try { return JSON.parse(store.text()) || {} } catch (e) { return {} } }
    function startMark() { marks = []; marking = true }
    function cancelMark() { marks = []; marking = false }
    function tap(pos) {
        if (!marking) return
        marks = marks.concat([pos])
        if (marks.length < lines.length) return
        const all = saved()
        all[key] = marks
        store.setText(JSON.stringify(all))
        marking = false
        apply(cache[key])
    }
    function resetMarks() {
        const all = saved()
        delete all[key]
        store.setText(JSON.stringify(all))
        apply(cache[key])
    }

    function want(a, t, len) {
        length = len
        const k = a + "\n" + t
        if (k === key) return
        key = k; artist = a; title = t
        cancelMark(); custom = false
        lines = []; synced = false; cleaned = false
        if (t === "") { state = "none"; return }
        if (cache[k]) { apply(cache[k]); return }
        state = "loading"
        delay.restart()
    }

    function apply(res) {
        const m = saved()[key]
        custom = !res.synced && !!m && m.length === res.lines.length && m.length > 0
        lines = custom ? res.lines.map((l, i) => ({ t: m[i], text: l.text })) : res.lines
        synced = res.synced || custom
        state = res.lines.length ? "ok" : "none"
    }

    // убираем "(feat. ...)", "[...]" и хвосты вроде " - Remastered"
    function clean(t) { return t.replace(/\s*[\(\[].*?[\)\]]/g, "").replace(/\s+-\s+.*$/, "").trim() }

    function fetch() {
        if (proc.running) return          // после завершения запустим заново
        reqKey = key
        proc.command = ["curl", "-sfG", "--max-time", "12", "-A", "quickshell-lyrics", "https://lrclib.net/api/search",
                        "--data-urlencode", "track_name=" + (cleaned ? clean(title) : title),
                        "--data-urlencode", "artist_name=" + artist]
        proc.running = true
    }

    function parse(list) {
        const diff = x => Math.abs((x.duration || 0) - length)
        const sorted = list.filter(x => x.syncedLyrics || x.plainLyrics).sort((a, b) => diff(a) - diff(b))
        // тайминги берём только если длина совпадает, иначе это другая версия трека
        const timed = sorted.find(x => x.syncedLyrics && diff(x) <= 4)
        if (timed) {
            const out = []
            for (const row of timed.syncedLyrics.split("\n")) {
                const m = row.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/)
                if (m) out.push({ t: parseInt(m[1]) * 60 + parseFloat(m[2]), text: m[3] || "\u266a" })
            }
            return { synced: true, lines: out }
        }
        const plain = sorted.find(x => x.plainLyrics)
        return { synced: false, lines: plain ? plain.plainLyrics.split("\n").filter(s => s.trim() !== "").map(s => ({ t: -1, text: s })) : [] }
    }

    Timer { id: delay; interval: 500; onTriggered: root.fetch() }

    Process {
        id: proc
        stdout: StdioCollector { id: out }
        onExited: code => {
            if (root.reqKey !== root.key) { delay.restart(); return }
            if (code !== 0) { root.state = "error"; root.key = ""; return }
            try {
                const res = root.parse(JSON.parse(out.text))
                if (res.lines.length === 0 && !root.cleaned && root.clean(root.title) !== root.title) {
                    root.cleaned = true; delay.restart(); return
                }
                root.cache[root.key] = res
                root.apply(res)
            } catch (e) { root.state = "error" }
        }
    }
}
