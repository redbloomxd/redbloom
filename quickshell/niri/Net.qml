pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    property bool ethUp: false
    property string ethName: ""
    property bool hasWifi: false
    property bool wifiEnabled: false
    property string wifiName: ""
    property var wifiList: []
    readonly property string summary: ethUp ? "Ethernet" : (wifiName !== "" ? wifiName : I18n.t("Нет сети"))

    Process {
        id: devProc
        command: ["env", "LC_ALL=C", "nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "dev"]
        stdout: StdioCollector {
            onStreamFinished: {
                let eu = false, en = "", hw = false, wn = ""
                for (const line of text.trim().split("\n")) {
                    const p = line.split(":")
                    if (p.length < 3) continue
                    const conn = p.slice(2).join(":")
                    if (p[0] === "ethernet" && p[1] === "connected") { eu = true; en = conn }
                    if (p[0] === "wifi") { hw = true; if (p[1] === "connected") wn = conn }
                }
                root.ethUp = eu; root.ethName = en; root.hasWifi = hw; root.wifiName = wn
            }
        }
    }
    Process {
        id: radioProc
        command: ["env", "LC_ALL=C", "nmcli", "radio", "wifi"]
        stdout: StdioCollector { onStreamFinished: root.wifiEnabled = text.trim() === "enabled" }
    }
    Process {
        id: listProc
        command: ["env", "LC_ALL=C", "nmcli", "-t", "-f", "IN-USE,SIGNAL,SECURITY,SSID", "dev", "wifi", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                const seen = {}
                for (const line of text.trim().split("\n")) {
                    const p = line.split(":")
                    if (p.length < 4) continue
                    const ssid = p.slice(3).join(":").replace(/\\/g, "")
                    if (ssid === "" || seen[ssid]) continue
                    seen[ssid] = true
                    out.push({ ssid: ssid, signal: parseInt(p[1]) || 0, secure: p[2] !== "", active: p[0] === "*" })
                }
                out.sort((a, b) => (b.active - a.active) || (b.signal - a.signal))
                root.wifiList = out.slice(0, 6)
            }
        }
    }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

    function refresh() {
        if (!devProc.running) devProc.running = true
        if (!radioProc.running) radioProc.running = true
    }
    function refreshWifi() { if (hasWifi && !listProc.running) listProc.running = true }
    function setWifi(on) {
        wifiEnabled = on
        Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"])
    }
    function connect(ssid) { Quickshell.execDetached(["nmcli", "dev", "wifi", "connect", ssid]) }
}
