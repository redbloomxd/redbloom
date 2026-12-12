import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: tw
    readonly property string pos: Settings.cfg.toastPos
    readonly property bool atTop: pos[0] === "t"
    readonly property bool atLeft: pos[1] === "l"
    anchors { top: tw.atTop; bottom: !tw.atTop; left: tw.atLeft; right: !tw.atLeft }
    margins { bottom: Theme.frameW + 8; right: Theme.frameW + 8; top: Theme.topH + Theme.frameW + 8; left: Theme.barW + 8 }
    implicitWidth: Settings.cfg.toastWidth
    implicitHeight: Math.max(1, col.implicitHeight)
    visible: Notifs.server.trackedNotifications.values.length > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay

    ColumnLayout {
        id: col
        width: parent.width
        spacing: 8

        Repeater {
            model: Notifs.server.trackedNotifications
            delegate: Rectangle {
                id: card
                required property var modelData
                readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
                property bool byClick: false
                Layout.fillWidth: true
                implicitHeight: Math.max(48, txt.implicitHeight) + 28
                radius: Theme.cardR
                color: Theme.accentContainer
                border.width: critical ? 2 : 0
                border.color: Theme.danger

                // пружиной въезжает справа, уезжает обратно
                opacity: 0
                scale: 0.8
                transform: Translate { id: shift; x: tw.atLeft ? -120 : 120 }

                ParallelAnimation {
                    id: enter
                    NumberAnimation { target: card; property: "opacity"; to: 1; duration: 200 }
                    NumberAnimation { target: card; property: "scale"; to: 1; duration: 460; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring }
                    NumberAnimation { target: shift; property: "x"; to: 0; duration: 460; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring }
                }
                SequentialAnimation {
                    id: leave
                    ParallelAnimation {
                        NumberAnimation { target: card; property: "opacity"; to: 0; duration: 220 }
                        NumberAnimation { target: shift; property: "x"; to: tw.atLeft ? -380 : 380; duration: 240; easing.type: Easing.InCubic }
                    }
                    ScriptAction { script: card.byClick ? card.modelData.dismiss() : card.modelData.expire() }
                }
                function close(click) { if (!leave.running) { byClick = click; enter.stop(); leave.start() } }
                Component.onCompleted: enter.start()

                Item {
                    id: badge
                    width: 44; height: 44
                    anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                    Cookie { anchors.fill: parent; color: card.critical ? Theme.danger : Theme.accent; lobes: 9 }
                    Icon { anchors.centerIn: parent; glyph: "\uf0f3"; color: card.critical ? Theme.solid : Theme.inkAccent; size: 17 }
                }
                ColumnLayout {
                    id: txt
                    anchors { left: badge.right; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 16 }
                    spacing: 2
                    Txt { text: card.modelData.summary; Layout.fillWidth: true; wrapMode: Text.Wrap; color: Theme.inkAccentContainer; font.pixelSize: 14; font.weight: Font.Black }
                    Txt {
                        visible: text !== ""
                        text: card.modelData.body
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        maximumLineCount: 4
                        elide: Text.ElideRight
                        color: Qt.alpha(Theme.inkAccentContainer, 0.8)
                        font.pixelSize: 12
                    }
                }

                // полоска: сколько осталось до исчезновения
                Rectangle {
                    id: life
                    property real remain: 1
                    visible: !card.critical
                    anchors { left: parent.left; bottom: parent.bottom; leftMargin: 24; bottomMargin: 6 }
                    width: (card.width - 48) * remain
                    height: 3; radius: 1.5
                    color: Theme.accent
                    NumberAnimation on remain {
                        running: !card.critical
                        from: 1; to: 0
                        duration: card.modelData.expireTimeout > 0 ? card.modelData.expireTimeout * 1000 : 5000
                        onFinished: card.close(false)
                    }
                }

                MouseArea { anchors.fill: parent; onClicked: card.close(true) }
            }
        }
    }
}
