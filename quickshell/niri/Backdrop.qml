import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: win
    visible: Ui.panel !== "" && Ui.panel !== "power" && Ui.panel !== "settings"
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    mask: Region { x: Theme.barL; y: Theme.barT; width: Math.max(1, win.width - Theme.barL - Theme.barR); height: Math.max(1, win.height - Theme.barT - Theme.barB) }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: Ui.close() }
}
