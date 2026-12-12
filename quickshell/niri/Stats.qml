pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    property int cpu: 0
    property int ram: 0
    property int cpuTemp: 0
    property int gpuUtil: 0
    property int gpuTemp: 0
    property int vramUsed: 0
    property int vramTotal: 0

    Process {
        running: Settings.cfg.showStats || Ui.panel === "dashboard" || Ui.panel === "tasks"
        command: ["sh", Quickshell.shellPath("stats.sh")]
        stdout: SplitParser {
            onRead: line => {
                const p = line.split("|")
                if (p.length < 3) return
                root.cpu = parseInt(p[0]) || 0
                root.ram = parseInt(p[1]) || 0
                root.cpuTemp = parseInt(p[2]) || 0
                if (p.length > 3 && p[3].trim() !== "") {
                    const g = p[3].split(",").map(x => parseFloat(x.trim()))
                    root.gpuUtil = Math.round(g[0]) || 0
                    root.gpuTemp = Math.round(g[1]) || 0
                    root.vramUsed = Math.round(g[2]) || 0
                    root.vramTotal = Math.round(g[3]) || 0
                }
            }
        }
    }
}
