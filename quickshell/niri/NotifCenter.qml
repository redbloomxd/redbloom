import QtQuick
import QtQuick.Layouts

PopupPanel {
    name: "notifs"
    pw: 380
    onVisibleChanged: if (visible) Notifs.unread = 0

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Txt { text: I18n.t("Уведомления"); font.family: Theme.headFont; font.variableAxes: Theme.headAxes; font.capitalization: Theme.nothing ? Font.AllUppercase : Font.MixedCase; font.weight: Font.Black; font.pixelSize: 24; Layout.fillWidth: true }
        Icon { glyph: "\uf186"; color: Notifs.dnd ? Theme.accent : Theme.dim }
        Toggle { checked: Notifs.dnd; onToggled: v => Notifs.dnd = v }
        Icon {
            glyph: "\uf1f8"; Layout.preferredWidth: 26
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notifs.clear() }
        }
    }
    Txt { visible: Notifs.dnd; text: I18n.t("Не беспокоить: всплывающие окна выключены"); color: Theme.dim; font.pixelSize: 12 }
    Txt { visible: Notifs.history.length === 0; text: I18n.t("Пока пусто"); color: Theme.dim; Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 10; Layout.bottomMargin: 10 }

    Repeater {
        model: Notifs.history.slice(0, 8)
        delegate: Rectangle {
            id: note
            required property var modelData
            required property int index
            opacity: 0
            transform: Translate { id: noteShift; x: 60 }
            SequentialAnimation {
                id: noteIn
                PropertyAction { target: note; property: "opacity"; value: 0 }
                PropertyAction { target: noteShift; property: "x"; value: 60 }
                PauseAnimation { duration: note.index * 45 }
                ParallelAnimation {
                    NumberAnimation { target: note; property: "opacity"; to: 1; duration: 200 }
                    NumberAnimation { target: noteShift; property: "x"; to: 0; duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring }
                }
            }
            Component.onCompleted: noteIn.restart()
            Connections { target: Ui; function onPanelChanged() { if (Ui.panel === "notifs") noteIn.restart() } }
            Layout.fillWidth: true
            implicitHeight: nc.implicitHeight + 20
            readonly property bool first: index === 0
            readonly property bool last: index === Math.min(Notifs.history.length, 8) - 1
            topLeftRadius: first ? 28 : 6
            topRightRadius: first ? 28 : 6
            bottomLeftRadius: last ? 28 : 6
            bottomRightRadius: last ? 28 : 6
            Layout.topMargin: first ? 0 : -6
            color: Theme.card
            ColumnLayout {
                id: nc
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    Txt { text: modelData.app; color: Theme.accent; font.pixelSize: 11; Layout.fillWidth: true; elide: Text.ElideRight }
                    Txt { text: Qt.formatDateTime(modelData.time, "HH:mm"); color: Theme.dim; font.pixelSize: 11 }
                }
                Txt { text: modelData.summary; Layout.fillWidth: true; wrapMode: Text.Wrap; font.weight: Font.DemiBold }
                Txt { visible: modelData.body !== ""; text: modelData.body; Layout.fillWidth: true; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; color: Theme.dim; font.pixelSize: 12 }
            }
        }
    }
}
