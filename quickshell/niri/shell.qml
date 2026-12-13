import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    Desktop {}
    Frame {}
    Backdrop {}
    NotifToasts {}
    Dashboard {}
    PowerMenu {}
    ControlCenter {}
    NotifCenter {}
    SettingsWindow {}
    Launcher {}
    ClipboardPanel {}
    CaptureMenu {}
    TaskManager {}
    LayoutPicker {}
    Osk {}

    IpcHandler {
        target: "shell"
        function tasks(): void { Ui.toggle("tasks") }
        function launcher(): void { Ui.toggle("launcher") }
        function clipboard(): void { Ui.toggle("clipboard") }
        function controlcenter(): void { Ui.toggle("controlcenter") }
        function notifications(): void { Ui.toggle("notifs") }
        function power(): void { Ui.toggle("power") }
        function settings(): void { Ui.toggle("settings") }
        function capture(): void { if (Cap.recording) Cap.stop(); else Ui.capturing = !Ui.capturing }
        function record(): void { Cap.recordFocused() }
        function stoprecord(): void { Cap.stop() }
        function cancelcapture(): void { Cap.cancel() }
        function modetoggle(): void { Cap.toggleMode() }
        function captest(mode: string, kind: string): void { Settings.cfg.capMode = mode; Cap.capture(kind, Quickshell.screens[0], { x: 100, y: 100, w: 401, h: 301 }) }
        function dashboard(): void { Ui.toggle("dashboard") }
        function calendar(): void { Ui.toggle("dashboard") }
        function close(): void { Ui.capturing = false; Ui.close() }
    }
}

