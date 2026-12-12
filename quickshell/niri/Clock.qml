pragma Singleton
import Quickshell
import QtQuick

Singleton {
    property alias date: clk.date
    SystemClock { id: clk; precision: SystemClock.Minutes }
}
