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
        function captureall(): void { Cap.capture("all", null, null) }
        function record(): void { Cap.recordFocused() }
        function stoprecord(): void { Cap.stop() }
        function cancelcapture(): void { Cap.cancel() }
        function dashboard(): void { Ui.toggle("dashboard") }
        function calendar(): void { Ui.toggle("dashboard") }
        function close(): void { Ui.capturing = false; Ui.close() }
    }
}

