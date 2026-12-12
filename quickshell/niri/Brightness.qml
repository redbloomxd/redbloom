pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Яркость экрана. Только устройства класса backlight (не светодиоды клавиатуры и т.п.)
Singleton {
    id: root
    property bool available: false
    property real value: 0

    Process {
        running: true
        command: ["brightnessctl", "--class=backlight", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",")
                if (f.length >= 5 && f[1] !== "") { root.available = true; root.value = (parseInt(f[3]) || 0) / 100 }
            }
        }
    }
    function set(v) {
        value = Math.max(0.01, Math.min(1, v))
        Quickshell.execDetached(["brightnessctl", "--class=backlight", "set", Math.round(value * 100) + "%"])
    }
}
