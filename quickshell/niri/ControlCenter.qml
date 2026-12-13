import Quickshell
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts

PopupPanel {
    id: cc
    name: "controlcenter"
    pw: 420
    onVisibleChanged: if (visible) { Net.refresh(); Net.refreshWifi() }

    // большая плитка: включённая становится цветной и "квадратнее"
    component Tile: Rectangle {
        id: tile
        property string glyph
        property bool brand: false
        property string title
        property string sub
        property bool on: false
        readonly property color ink: on ? Theme.inkAccent : Theme.fg
        signal clicked()
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 72
        radius: Theme.nothing ? 36 : (tm.pressed ? 12 : (on ? 24 : 36))
        border.width: on ? 0 : Theme.borderW
        border.color: Theme.border
        color: on ? Theme.accent : Theme.card
        scale: tm.pressed ? 0.95 : 1
        Behavior on radius { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
        Behavior on color { ColorAnimation { duration: 180 } }
        RowLayout {
            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
            spacing: 12
            Item {
                implicitWidth: 44; implicitHeight: 44
                Cookie { anchors.fill: parent; color: Qt.alpha(tile.ink, 0.14); lobes: 8 }
                Icon { anchors.centerIn: parent; glyph: tile.glyph; brand: tile.brand; color: tile.ink; size: 17 }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Txt { text: tile.title; Layout.fillWidth: true; elide: Text.ElideRight; color: tile.ink; font.pixelSize: 14; font.weight: Font.Bold }
                Txt { text: tile.sub; Layout.fillWidth: true; elide: Text.ElideRight; color: Qt.alpha(tile.ink, 0.75); font.pixelSize: 12 }
            }
        }
        MouseArea { id: tm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tile.clicked() }
    }

    component Header: Txt {
        color: Theme.accent
        font.pixelSize: 13; font.weight: Font.Bold
        Layout.leftMargin: 8; Layout.topMargin: 6
    }

    Txt { text: I18n.t("Управление"); font.family: Theme.headFont; font.variableAxes: Theme.headAxes; font.capitalization: Theme.nothing ? Font.AllUppercase : Font.MixedCase; font.pixelSize: 26; font.weight: Font.Black; Layout.leftMargin: 8 }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        rowSpacing: 8
        columnSpacing: 8

        Tile {
            glyph: Audio.volGlyph; title: I18n.t("Звук")
            sub: Audio.muted ? I18n.t("Выключен") : Math.round(Audio.vol * 100) + "%"
            on: !Audio.muted
            onClicked: Audio.toggleMute()
        }
        Tile {
            glyph: Audio.micMuted ? "\uf131" : "\uf130"; title: I18n.t("Микрофон")
            sub: Audio.micMuted ? I18n.t("Выключен") : I18n.t("Включён")
            on: !Audio.micMuted
            onClicked: Audio.toggleMic()
        }
        Tile {
            glyph: "\uf186"; title: I18n.t("Не беспокоить")
            sub: Notifs.dnd ? I18n.t("Включено") : I18n.t("Выключено")
            on: Notifs.dnd
            onClicked: Notifs.dnd = !Notifs.dnd
        }
        Tile {
            glyph: Net.ethUp ? "\uf796" : "\uf1eb"
            title: Net.ethUp ? "Ethernet" : "Wi-Fi"
            sub: Net.ethUp ? Net.ethName : (Net.wifiName !== "" ? Net.wifiName : I18n.t("Нет подключения"))
            on: Net.ethUp || Net.wifiEnabled
            onClicked: if (!Net.ethUp && Net.hasWifi) { Net.setWifi(!Net.wifiEnabled); wifiRefresh.restart() }
        }
        Tile {
            visible: Bluetooth.defaultAdapter !== null
            glyph: "\uf293"; brand: true; title: "Bluetooth"
            on: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.enabled : false
            sub: on ? I18n.t("Включён") : I18n.t("Выключен")
            onClicked: if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled
        }
    }
    Timer { id: wifiRefresh; interval: 2500; onTriggered: { Net.refresh(); Net.refreshWifi() } }

    // ---- слайдеры ----
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 4
        spacing: 10
        Icon { glyph: Audio.volGlyph; color: Theme.accent; Layout.preferredWidth: 24; size: 17 }
        Slider { Layout.fillWidth: true; value: Audio.vol; onMoved: v => Audio.setVol(v) }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Icon { glyph: "\uf130"; color: Theme.accent; Layout.preferredWidth: 24; size: 17 }
        Slider { Layout.fillWidth: true; value: Audio.micVol; onMoved: v => Audio.setMic(v) }
    }
    RowLayout {
        visible: Brightness.available
        Layout.fillWidth: true
        spacing: 10
        Icon { glyph: "\uf185"; color: Theme.accent; Layout.preferredWidth: 24; size: 17 }
        Slider { Layout.fillWidth: true; value: Brightness.value; onMoved: v => Brightness.set(v) }
    }

    Header { text: I18n.t("Устройство вывода") }
    Repeater {
        model: Audio.sinks
        delegate: ListRow {
            required property var modelData
            implicitHeight: 48
            active: Audio.sink !== null && modelData.name === Audio.sink.name
            onClicked: Audio.setDefault(modelData)
            Icon { glyph: "\uf025"; color: parent.parent.active ? Theme.accent : Theme.dim }
            Txt { text: modelData.description || modelData.name; elide: Text.ElideRight; Layout.fillWidth: true }
        }
    }

    Header { text: I18n.t("Сети Wi-Fi"); visible: Net.hasWifi && Net.wifiEnabled }
    Repeater {
        model: Net.hasWifi && Net.wifiEnabled ? Net.wifiList : []
        delegate: ListRow {
            required property var modelData
            implicitHeight: 44
            active: modelData.active
            onClicked: Net.connect(modelData.ssid)
            Icon { glyph: modelData.secure ? "\uf023" : "\uf09c"; color: Theme.dim; size: 12 }
            Txt { text: modelData.ssid; Layout.fillWidth: true; elide: Text.ElideRight }
            Txt { text: modelData.signal + "%"; color: Theme.dim; font.pixelSize: 12 }
        }
    }

    Header { text: I18n.t("Устройства Bluetooth"); visible: Bluetooth.defaultAdapter !== null && Bluetooth.defaultAdapter.enabled }
    Repeater {
        model: Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled ? Bluetooth.devices : null
        delegate: ListRow {
            required property var modelData
            visible: modelData.paired || modelData.connected
            active: modelData.connected
            onClicked: { if (modelData.connected) modelData.disconnect(); else modelData.connect() }
            Icon { glyph: "\uf293"; brand: true; color: modelData.connected ? Theme.accent : Theme.dim }
            Txt { text: modelData.name || modelData.address; Layout.fillWidth: true; elide: Text.ElideRight }
            Txt { text: modelData.connected ? I18n.t("подключено") : ""; color: Theme.dim; font.pixelSize: 12 }
        }
    }
}
