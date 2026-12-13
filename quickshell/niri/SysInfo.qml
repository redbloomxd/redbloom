pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Название ОС, имя пользователя, аптайм
Singleton {
    id: root
    property string os: "Linux"
    property string user: Quickshell.env("USER") || ""
    property string uptime: ""

    function refresh() { if (!proc.running) proc.running = true }

    function fmt(sec) {
        const d = Math.floor(sec / 86400)
        const h = Math.floor((sec % 86400) / 3600)
        const m = Math.floor((sec % 3600) / 60)
        if (d > 0) return d + I18n.t(" д ") + h + I18n.t(" ч")
        if (h > 0) return h + I18n.t(" ч ") + m + I18n.t(" мин")
        return m + I18n.t(" мин")
    }

    Process {
        id: proc
        running: true
        command: ["sh", "-c", ". /etc/os-release 2>/dev/null; echo \"${PRETTY_NAME:-Linux}\"; cut -d' ' -f1 /proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n")
                if (l.length > 0 && l[0] !== "") root.os = l[0]
                if (l.length > 1) root.uptime = root.fmt(parseFloat(l[1]) || 0)
            }
        }
    }
}
