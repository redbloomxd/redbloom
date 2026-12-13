pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    property var workspaces: []
    property string windowTitle: ""
    property string windowAppId: ""
    property string layoutName: ""
    property bool overviewOpen: false

    Process {
        id: wsProc
        command: ["niri", "msg", "--json", "workspaces"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.workspaces = JSON.parse(text).sort((a, b) => a.idx - b.idx) } catch (e) {} }
        }
    }
    Process {
        id: winProc
        command: ["niri", "msg", "--json", "focused-window"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const w = JSON.parse(text); root.windowTitle = w ? (w.title || w.app_id || "") : ""; root.windowAppId = w ? (w.app_id || "") : "" }
                catch (e) { root.windowTitle = ""; root.windowAppId = "" }
            }
        }
    }
    Process {
        id: layProc
        command: ["niri", "msg", "--json", "keyboard-layouts"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const l = JSON.parse(text); root.layoutName = l.names[l.current_idx].substring(0, 2).toUpperCase() }
                catch (e) {}
            }
        }
    }
    Process {
        running: true
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: data => {
                if (data.indexOf("OverviewOpenedOrClosed") !== -1) {
                    try { root.overviewOpen = !!JSON.parse(data).OverviewOpenedOrClosed.is_open } catch (e) {}
                }
                debounce.restart()
            }
        }
    }
    Timer { id: debounce; interval: 60; onTriggered: root.refresh() }

    function refresh() {
        if (!wsProc.running) wsProc.running = true
        if (!winProc.running) winProc.running = true
        if (!layProc.running) layProc.running = true
    }
    function focusWorkspace(idx) { Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(idx)]) }
    Component.onCompleted: refresh()
}
