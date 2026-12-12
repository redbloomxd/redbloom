pragma Singleton
import Quickshell
import QtQuick

Singleton {
    property string panel: ""
    property real popY: 540
    // оверлей скриншота живёт отдельно, чтобы открытые панели не закрывались и попадали в кадр
    property bool capturing: false
    function toggle(name) { panel = (panel === name) ? "" : name }
    function close() { panel = "" }
}
