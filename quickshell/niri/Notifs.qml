pragma Singleton
import Quickshell
import Quickshell.Services.Notifications
import QtQuick

Singleton {
    id: root
    property var history: []
    property int unread: 0
    property bool dnd: false
    property alias server: srv

    NotificationServer {
        id: srv
        bodySupported: true
        keepOnReload: true
        onNotification: n => {
            const item = { app: n.appName, summary: n.summary, body: n.body, time: new Date() }
            root.history = [item].concat(root.history).slice(0, 50)
            root.unread++
            if (!root.dnd) n.tracked = true
        }
    }
    function clear() { history = []; unread = 0 }
}
