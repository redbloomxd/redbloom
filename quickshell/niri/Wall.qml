pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    property var images: []

    Process {
        id: ls
        command: ["sh", "-c", "ls -1 $HOME/Pictures/*.png $HOME/Pictures/*.jpg $HOME/Pictures/*.jpeg $HOME/Pictures/*.webp 2>/dev/null | head -24"]
        stdout: StdioCollector {
            onStreamFinished: root.images = text.trim().split("\n").filter(x => x !== "")
        }
    }
    function refresh() { if (!ls.running) ls.running = true }
    function apply(path, variant) {
        Settings.cfg.wallpaper = path
        Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/apply.sh"), path, variant])
    }
    // смена темы дёргается несколько раз подряд: берём только последнее значение
    property string pendingMode: ""
    Timer {
        id: themeDebounce
        interval: 350
        onTriggered: Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/apply.sh"), "", Settings.cfg.variant, root.pendingMode])
    }
    function theme(mode) { pendingMode = mode; themeDebounce.restart() }
    function recolor(variant) {
        Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/apply.sh"), "", variant])
    }
}
