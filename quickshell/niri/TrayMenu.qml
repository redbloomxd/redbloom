import Quickshell
import QtQuick

// Меню значка трея в стиле шелла
PopupWindow {
    id: menu
    property var path: []                 // стек: корневое меню и открытые подменю
    readonly property var current: path.length > 0 ? path[path.length - 1] : null

    function close() { visible = false; path = [] }
    function open(handle, item) {
        const same = visible && path.length > 0 && path[0] === handle
        close()
        if (same) return
        const p = item.mapToItem(null, 0, 0)
        anchor.rect.x = p.x - 8
        anchor.rect.y = p.y - 12
        anchor.rect.width = item.width + 16
        anchor.rect.height = item.height + 24
        path = [handle]
        visible = true
        appear.restart()
    }

    // меню раскрывается от бара внутрь экрана
    anchor.edges: Theme.side === "left" ? Edges.Right : (Theme.side === "right" ? Edges.Left : (Theme.side === "top" ? Edges.Bottom : Edges.Top))
    anchor.gravity: Theme.side === "left" ? Edges.Right : (Theme.side === "right" ? Edges.Left : (Theme.side === "top" ? Edges.Bottom : Edges.Top))
    grabFocus: true                       // клик мимо закрывает меню
    onVisibleChanged: if (!visible) path = []
    implicitWidth: 260
    implicitHeight: Math.max(1, col.implicitHeight + 16)
    color: "transparent"

    QsMenuOpener { id: opener; menu: menu.current }

    component Row_: Rectangle {
        id: r
        property string label
        property string mark: ""
        property bool active: true
        signal picked()
        width: parent.width
        height: 36
        radius: hover.pressed ? 8 : 16
        color: hover.containsMouse && active ? Theme.accentSoft : "transparent"
        Txt {
            anchors { left: parent.left; right: tail.left; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 8 }
            text: r.label
            elide: Text.ElideRight
            color: r.active ? (hover.containsMouse ? Theme.inkAccentSoft : Theme.fg) : Theme.faint
        }
        Txt {
            id: tail
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            text: r.mark
            color: Theme.accent
        }
        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (r.active) r.picked()
        }
    }

    ParallelAnimation {
        id: appear
        NumberAnimation { target: sheet; property: "opacity"; from: 0; to: 1; duration: 160 }
        NumberAnimation { target: sheet; property: "scale"; from: 0.8; to: 1; duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring }
    }

    Rectangle {
        id: sheet
        transformOrigin: Theme.vertical ? Item.Left : Item.Top
        anchors.fill: parent
        radius: 24
        color: Theme.solid
        border.width: 1
        border.color: Theme.border

        Column {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
            spacing: 2

            Row_ {
                visible: menu.path.length > 1
                label: I18n.t("\u2190 Назад")
                onPicked: menu.path = menu.path.slice(0, -1)
            }
            Repeater {
                model: opener.children
                delegate: Item {
                    id: entry
                    required property var modelData
                    width: col.width
                    height: modelData.isSeparator ? 9 : 36
                    Rectangle {
                        visible: entry.modelData.isSeparator
                        anchors.centerIn: parent
                        width: parent.width - 24; height: 1
                        color: Theme.border
                    }
                    Row_ {
                        visible: !entry.modelData.isSeparator
                        label: entry.modelData.text.replace(/_(?=\S)/, "")
                        active: entry.modelData.enabled
                        mark: entry.modelData.hasChildren ? "\u203a" : (entry.modelData.checkState === Qt.Checked ? "\u2713" : "")
                        onPicked: {
                            if (entry.modelData.hasChildren) menu.path = menu.path.concat([entry.modelData])
                            else { entry.modelData.triggered(); menu.close() }
                        }
                    }
                }
            }
        }
    }
}
