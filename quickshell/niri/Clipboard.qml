pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// История буфера обмена (текст и картинки). Сохраняется на диск между перезапусками.
Singleton {
    id: root
    property var history: []
    readonly property int maxItems: 60
    readonly property int maxLen: 200000
    readonly property string file: Quickshell.env("HOME") + "/.local/state/niri-clipboard/history.json"

    readonly property string imgDir: Quickshell.env("HOME") + "/.local/state/niri-clipboard/images"
    readonly property string imgMark: "\u0001img:"
    function isImage(e) { return e.startsWith(imgMark) }
    function imagePath(e) { return e.slice(imgMark.length) }
    function drop(list) {
        const files = list.filter(e => isImage(e)).map(e => imagePath(e))
        if (files.length > 0) Quickshell.execDetached(["rm", "-f", "--"].concat(files))
    }

    function add(text) {
        if (!text || text.trim() === "" || text.length > maxLen) return
        if (root.history.length > 0 && root.history[0] === text) return
        const h = root.history.filter(t => t !== text)
        h.unshift(text)
        drop(h.slice(maxItems))
        root.history = h.slice(0, maxItems)
        save()
    }
    function remove(text) { drop([text]); root.history = root.history.filter(t => t !== text); save() }
    function clear() { drop(root.history); root.history = []; save() }
    function copy(text) {
        if (isImage(text)) Quickshell.execDetached(["sh", "-c", "wl-copy --type image/png < \"$1\"", "sh", imagePath(text)])
        else Quickshell.execDetached(["wl-copy", "--", text])
    }

    function save() { store.setText(JSON.stringify(root.history)) }
    function load() {
        try {
            const a = JSON.parse(store.text())
            if (Array.isArray(a)) root.history = a.filter(t => typeof t === "string").slice(0, maxItems)
        } catch (e) {}
    }

    FileView {
        id: store
        path: root.file
        blockLoading: true
    }
    Component.onCompleted: load()

    // на каждое копирование wl-paste запускает python, который выводит текст одной JSON-строкой
    Process {
        id: watcher
        running: true
        command: ["wl-paste", "--type", "text", "--watch", "python3", "-c",
                  "import sys,json;print(json.dumps(sys.stdin.buffer.read().decode('utf-8','replace')),flush=True)"]
        stdout: SplitParser {
            onRead: line => {
                if (line === "") return
                try { root.add(JSON.parse(line)) } catch (e) {}
            }
        }
        onExited: restart.start()
    }
    // то же самое для картинок: PNG сохраняется в файл, в историю идёт путь
    Process {
        id: imageWatcher
        running: true
        command: ["wl-paste", "--type", "image/png", "--watch", "python3", "-c",
                  "import sys,os,json,hashlib\nos.umask(0o077)\nd=sys.argv[1]\nb=sys.stdin.buffer.read()\nif b[1:4]==b'PNG' and len(b)<20000000:\n os.makedirs(d,exist_ok=True)\n p=os.path.join(d,hashlib.sha1(b).hexdigest()+'.png')\n open(p,'wb').write(b)\n print(json.dumps(chr(1)+'img:'+p),flush=True)",
                  root.imgDir]
        stdout: SplitParser {
            onRead: line => {
                if (line === "") return
                try { root.add(JSON.parse(line)) } catch (e) {}
            }
        }
        onExited: imageRestart.start()
    }
    Timer { id: imageRestart; interval: 2000; onTriggered: imageWatcher.running = true }

    Timer { id: restart; interval: 2000; onTriggered: watcher.running = true }
}
