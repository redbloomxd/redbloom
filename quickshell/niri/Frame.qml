import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import QtQuick
import QtQuick.Layouts

// Бар в трёх стилях: top, left, frame (Settings.cfg.barStyle)
Scope {
    id: root
    readonly property bool vert: Theme.vertical
    readonly property bool framed: Theme.framed

    // ---------- сам бар ----------
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors {
                top: Theme.side !== "bottom"
                bottom: Theme.side !== "top"
                left: Theme.side !== "right"
                right: Theme.side !== "left"
            }
            implicitWidth: Theme.vertical ? Theme.barThick : 0
            implicitHeight: Theme.vertical ? 0 : Theme.barThick
            color: "transparent"

            // в оверлее niri бар плавно прячется и не ловит мышь
            property real ovAlpha: Niri.overviewOpen ? 0 : 1
            Behavior on ovAlpha { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            contentItem.opacity: ovAlpha
            mask: Niri.overviewOpen ? emptyMask : null
            Region { id: emptyMask }

            TrayMenu { id: trayMenu; anchor.window: win }

            // группа значков: ряд или колонка
            component Group: Grid {
                columns: Theme.vertical ? 1 : 99
                spacing: 8
                horizontalItemAlignment: Grid.AlignHCenter
                verticalItemAlignment: Grid.AlignVCenter
            }
            component Chip: Rectangle {
                id: chip
                default property alias content: g.data
                property alias spacing: g.spacing
                property bool clickable: false
                property color bg: Theme.track
                signal clicked()
                implicitWidth: Theme.vertical ? 40 : g.implicitWidth + 20
                implicitHeight: Theme.vertical ? g.implicitHeight + 16 : 38
                radius: Math.min(width, height) / 2
                border.width: Theme.nothing ? 1 : 0
                border.color: Theme.hairline
                color: clickable && cma.containsMouse ? Qt.tint(bg, Qt.alpha(Theme.fg, 0.08)) : bg
                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on implicitWidth { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                Behavior on implicitHeight { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                scale: clickable && cma.pressed ? 0.93 : 1
                Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                MouseArea {
                    id: cma
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: chip.clickable
                    cursorShape: Qt.PointingHandCursor
                    onClicked: chip.clicked()
                }
                Group { id: g; anchors.centerIn: parent; spacing: 6 }
            }

            Rectangle {
                id: bg
                anchors.fill: parent
                anchors.topMargin: Theme.framed ? 0 : 6
                anchors.leftMargin: Theme.framed ? 0 : (Theme.vertical ? 6 : 8)
                anchors.rightMargin: Theme.framed || Theme.vertical ? 0 : 8
                anchors.bottomMargin: Theme.vertical && !Theme.framed ? 6 : 0
                radius: Theme.framed ? 0 : Math.min(width, height) / 2
                color: Theme.frame
            }

            Item {
                anchors.fill: bg
                anchors.margins: Theme.vertical ? 8 : 6

                // ---- начало ----
                Group {
                    x: Theme.vertical ? (parent.width - width) / 2 : 0
                    y: Theme.vertical ? 0 : (parent.height - height) / 2
                    Item {
                        width: 40; height: 40
                        Cookie {
                            visible: !Theme.nothing
                            anchors.fill: parent
                            color: Theme.accent
                            lobes: 8; depth: 0.09
                            rotation: Ui.panel === "launcher" ? 90 : 0
                            Behavior on rotation { NumberAnimation { duration: 600; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                        }
                        Btn { visible: !Theme.nothing; anchors.centerIn: parent; size: 36; tint: Theme.inkAccent; glyph: "\uf009"; onClicked: Ui.toggle("launcher") }
                        // Nothing: сетка точек, центральная краснеет, пока лаунчер открыт
                        Item {
                            visible: Theme.nothing
                            anchors.fill: parent
                            Grid {
                                anchors.centerIn: parent
                                columns: 3; spacing: 4
                                Repeater {
                                    model: 9
                                    delegate: Rectangle {
                                        required property int index
                                        width: 5; height: 5; radius: 2.5 * Theme.dotRound
                                        color: index === 4 && Ui.panel === "launcher" ? Theme.danger : Theme.fg
                                        opacity: lma.containsMouse ? 1 : 0.8
                                        Behavior on color { ColorAnimation { duration: 140 } }
                                    }
                                }
                            }
                            MouseArea {
                                id: lma
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { Ui.popY = parent.mapToItem(null, 0, parent.height / 2).y; Ui.toggle("launcher") }
                            }
                        }
                    }
                    Chip {
                        visible: Settings.cfg.showWorkspaces
                        spacing: 4
                        Repeater {
                            // постоянное число кружков: они не пересоздаются, и переход анимируется
                            model: Settings.cfg.workspaceCount
                            delegate: Rectangle {
                                required property int index
                                readonly property var modelData: Niri.workspaces[index] || ({ idx: index + 1, is_active: false, output: "", active_window_id: null })
                                readonly property bool on: modelData.is_active
                                visible: modelData.output === win.screen.name
                                implicitWidth: Theme.nothing ? 18 : (on && !Theme.vertical ? 56 : 28)
                                implicitHeight: Theme.nothing ? 18 : (on && Theme.vertical ? 56 : 28)
                                radius: 14
                                color: Theme.nothing ? "transparent" : (on ? Theme.accent : (modelData.active_window_id !== null ? Theme.accentSoft : (wma.containsMouse ? Theme.hover : "transparent")))
                                Behavior on implicitWidth { NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                                Behavior on implicitHeight { NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                                Behavior on color { ColorAnimation { duration: 180 } }
                                scale: Theme.nothing ? (wma.pressed ? 0.8 : (wma.containsMouse ? 1.3 : 1)) : (wma.pressed ? 0.8 : (wma.containsMouse ? 1.12 : 1))
                                Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                                Rectangle {
                                    visible: Theme.nothing
                                    anchors.centerIn: parent
                                    width: on ? 10 : (modelData.active_window_id !== null ? 7 : 5)
                                    height: width; radius: width / 2 * Theme.dotRound
                                    color: on ? Theme.danger : (modelData.active_window_id !== null ? Theme.dim : Theme.dotOff)
                                    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                                    Behavior on color { ColorAnimation { duration: 160 } }
                                }
                                Txt {
                                    visible: !Theme.nothing
                                    anchors.centerIn: parent
                                    text: modelData.idx
                                    font.weight: Font.DemiBold
                                    color: parent.on ? Theme.inkAccent : (modelData.active_window_id !== null ? Theme.fg : Theme.dim)
                                }
                                MouseArea { id: wma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Niri.focusWorkspace(modelData.idx) }
                            }
                        }
                    }
                    Chip {
                        visible: !Theme.vertical && Settings.cfg.showWindow && Niri.windowTitle !== ""
                        Txt { text: Niri.windowTitle; elide: Text.ElideRight; width: Math.min(implicitWidth, 240); onTextChanged: titleFade.restart(); NumberAnimation on opacity { id: titleFade; from: 0; to: 1; duration: 260 } }
                    }
                    Chip {
                        visible: Settings.cfg.showMedia && Media.active && Media.title !== ""
                        bg: Theme.accentSoft
                        Txt { visible: !Theme.vertical; color: Theme.inkAccentSoft; font.weight: Font.Bold; text: Media.title; elide: Text.ElideRight; width: Math.min(implicitWidth, 180); onTextChanged: trackFade.restart(); NumberAnimation on opacity { id: trackFade; from: 0; to: 1; duration: 320 } }
                        Btn { size: 28; base: Theme.accent; glyph: Media.playing ? "\uf04c" : "\uf04b"; tint: Theme.inkAccent; onClicked: Media.toggle() }
                    }
                }

                // ---- часы по центру ----
                Chip {
                    visible: Settings.cfg.showClock
                    anchors.centerIn: parent
                    clickable: true
                    bg: Theme.accentContainer
                    spacing: Theme.vertical ? 0 : 10
                    onClicked: Ui.toggle("dashboard")
                    DotText { visible: Theme.matrix; padY: Theme.vertical ? 3 : 0; pixelSize: 30; text: Qt.formatDateTime(Clock.date, Theme.vertical ? Theme.hh : Theme.hhmm); color: Theme.fg; accent: Theme.danger; onTextChanged: dtick.restart(); NumberAnimation on opacity { id: dtick; from: 0.3; to: 1; duration: 300 } }
                    DotText { visible: Theme.matrix && Theme.vertical; padY: 3; pixelSize: 30; text: Qt.formatDateTime(Clock.date, "mm"); color: Theme.danger }
                    Txt { visible: !Theme.matrix; textFormat: Theme.nothing && !Theme.vertical ? Text.StyledText : Text.PlainText; text: Theme.nothing && !Theme.vertical ? Qt.formatDateTime(Clock.date, Theme.hh) + "<font color='" + Theme.danger + "'>:</font>" + Qt.formatDateTime(Clock.date, "mm") : Qt.formatDateTime(Clock.date, Theme.vertical ? Theme.hh : Theme.hhmm); color: Theme.inkAccentContainer; font.family: Theme.headFont; font.variableAxes: Theme.headAxes; font.capitalization: Theme.nothing ? Font.AllUppercase : Font.MixedCase; font.pixelSize: Theme.nothing ? 24 : 17; font.weight: Font.Black; onTextChanged: tick.restart(); NumberAnimation on scale { id: tick; from: 1.3; to: 1; duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                    Txt { visible: Theme.vertical && !Theme.matrix; text: Qt.formatDateTime(Clock.date, "mm"); font.family: Theme.headFont; font.variableAxes: Theme.headAxes; font.capitalization: Theme.nothing ? Font.AllUppercase : Font.MixedCase; font.pixelSize: Theme.nothing ? 24 : 17; font.weight: Font.Black; color: Theme.nothing ? Theme.danger : Theme.accent }
                    Txt { visible: !Theme.vertical; text: I18n.locale.toString(Clock.date, "ddd, d MMM"); color: Theme.nothing ? Theme.dim : Theme.inkAccentContainer; font.capitalization: Theme.nothing ? Font.AllUppercase : Font.MixedCase; font.pixelSize: Theme.nothing ? 11 : 13; font.weight: Font.Bold }
                }

                // ---- конец ----
                Group {
                    x: Theme.vertical ? (parent.width - width) / 2 : parent.width - width
                    y: Theme.vertical ? parent.height - height : (parent.height - height) / 2

                    Chip {
                        visible: Settings.cfg.showStats
                        clickable: true
                        bg: Theme.accentSoft
                        onClicked: Ui.toggle("tasks")
                        Icon { visible: !Theme.nothing; glyph: "\uf2db"; color: Theme.inkAccentSoft }
                        Txt { visible: Theme.nothing; text: "CPU"; color: Theme.dim; font.pixelSize: 10 }
                        Txt { text: Stats.cpu + "%"; color: Theme.inkAccentSoft; font.weight: Font.Bold; font.family: Theme.nothing ? Theme.headFont : Theme.font; font.variableAxes: Theme.nothing ? Theme.headAxes : ({}); font.pixelSize: Theme.nothing ? 17 : (Theme.vertical ? 11 : 13) }
                        Icon { visible: !Theme.nothing; glyph: "\uf390"; color: Theme.inkAccentSoft }
                        Txt { visible: Theme.nothing; text: "GPU"; color: Theme.dim; font.pixelSize: 10 }
                        Txt { text: Stats.gpuUtil + "%"; color: Theme.inkAccentSoft; font.weight: Font.Bold; font.family: Theme.nothing ? Theme.headFont : Theme.font; font.variableAxes: Theme.nothing ? Theme.headAxes : ({}); font.pixelSize: Theme.nothing ? 17 : (Theme.vertical ? 11 : 13) }
                        Icon { visible: !Theme.nothing; glyph: "\uf538"; color: Theme.inkAccentSoft }
                        Txt { visible: Theme.nothing; text: "RAM"; color: Theme.dim; font.pixelSize: 10 }
                        Txt { text: Stats.ram + "%"; color: Theme.inkAccentSoft; font.weight: Font.Bold; font.family: Theme.nothing ? Theme.headFont : Theme.font; font.variableAxes: Theme.nothing ? Theme.headAxes : ({}); font.pixelSize: Theme.nothing ? 17 : (Theme.vertical ? 11 : 13) }
                    }
                    Chip {
                        visible: Settings.cfg.showLayout
                        Txt { text: Niri.layoutName; color: Theme.accent }
                    }
                    Chip {
                        visible: Settings.cfg.showTray && SystemTray.items.values.length > 0
                        spacing: 10
                        Repeater {
                            model: SystemTray.items
                            delegate: Image {
                                required property var modelData
                                source: modelData.icon
                                width: 18; height: 18
                                sourceSize.width: 18; sourceSize.height: 18
                                id: trayIcon
                                scale: trayArea.pressed ? 0.8 : (trayArea.containsMouse ? 1.2 : 1)
                                Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spring } }
                                // те же эффекты Fun, что у остальных иконок
                                transform: [
                                    Rotation {
                                        origin.x: 9; origin.y: 9
                                        angle: Settings.cfg.cookieBob ? Settings.bobAngle : 0
                                    },
                                    Translate { y: Settings.cfg.cookieBob ? Settings.bobY : 0 },
                                    Scale {
                                        origin.x: 9; origin.y: 9
                                        xScale: Settings.cfg.cookieTween ? 1 + Settings.tweenS : 1
                                        yScale: Settings.cfg.cookieTween ? 1 - Settings.tweenS * 0.8 : 1
                                    }
                                ]
                                MouseArea {
                                    id: trayArea
                                    hoverEnabled: true
                                    anchors { fill: parent; margins: -5 }
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: m => {
                                        if (m.button === Qt.MiddleButton) modelData.secondaryActivate()
                                        else if (modelData.hasMenu) trayMenu.open(modelData.menu, trayIcon)
                                        else modelData.activate()
                                    }
                                }
                            }
                        }
                    }
                    Chip {
                        spacing: 2
                        Btn { visible: Settings.cfg.showNetwork; size: 30; glyph: Net.ethUp ? "\uf796" : "\uf1eb"; onClicked: Ui.toggle("controlcenter") }
                        Btn { visible: Settings.cfg.showBluetooth; size: 30; glyph: "\uf293"; brand: true; onClicked: Ui.toggle("controlcenter") }
                        Btn {
                            visible: Settings.cfg.showVolume
                            size: 30
                            glyph: Audio.volGlyph
                            tint: Audio.muted ? Theme.danger : Theme.fg
                            onClicked: Ui.toggle("controlcenter")
                            onRightClicked: Audio.toggleMute()
                            onScrolled: dy => Audio.setVol(Audio.vol + (dy > 0 ? 0.05 : -0.05))
                        }
                        Btn {
                            id: bell
                            visible: Settings.cfg.showNotifs
                            SequentialAnimation {
                                id: ring
                                NumberAnimation { target: bell; property: "rotation"; to: 24; duration: 80 }
                                NumberAnimation { target: bell; property: "rotation"; to: -20; duration: 110 }
                                NumberAnimation { target: bell; property: "rotation"; to: 14; duration: 100 }
                                NumberAnimation { target: bell; property: "rotation"; to: -8; duration: 90 }
                                NumberAnimation { target: bell; property: "rotation"; to: 0; duration: 80 }
                            }
                            Connections { target: Notifs; function onUnreadChanged() { if (Notifs.unread > 0) ring.restart() } }
                            size: 30
                            glyph: Notifs.dnd ? "\uf186" : "\uf0f3"
                            onClicked: Ui.toggle("notifs")
                            onRightClicked: Notifs.dnd = !Notifs.dnd
                            Rectangle { visible: Notifs.unread > 0; width: 8; height: 8; radius: 4; color: Theme.danger; anchors { right: parent.right; top: parent.top; margins: 4 } }
                        }
                    }
                    Btn {
                        visible: Settings.cfg.showCapture || Cap.busy
                        size: 38
                        base: Cap.recording ? Theme.danger : Theme.accentSoft
                        tint: Cap.recording ? Theme.solid : Theme.inkAccentSoft
                        glyph: Cap.countdown > 0 ? "" : (Cap.recording ? "\uf04d" : "\uf030")
                        active: Ui.capturing
                        // идёт запись -> стоп; отсчёт/выбор области -> отмена; иначе меню
                        onClicked: { if (Cap.recording) Cap.stop(); else if (Cap.countdown > 0) Cap.cancel(); else Ui.capturing = !Ui.capturing }
                        onRightClicked: Ui.capturing = !Ui.capturing
                        Txt { visible: Cap.countdown > 0; anchors.centerIn: parent; text: Cap.countdown; color: Theme.inkAccentSoft; font.pixelSize: 17; font.weight: Font.Bold }
                        Rectangle {
                            visible: Cap.live
                            width: 8; height: 8; radius: 4; color: Theme.solid
                            anchors { right: parent.right; top: parent.top; margins: 3 }
                            SequentialAnimation on opacity { running: Cap.live; loops: Animation.Infinite; NumberAnimation { to: 0.2; duration: 600 } NumberAnimation { to: 1; duration: 600 } }
                        }
                    }
                    Btn { visible: Settings.cfg.showSettings; size: 38; base: Theme.accentSoft; tint: Theme.inkAccentSoft; glyph: "\uf013"; active: Ui.panel === "settings"; onClicked: Ui.toggle("settings") }
                    Btn { visible: Settings.cfg.showPower; size: 38; base: Theme.danger; glyph: "\uf011"; tint: Theme.solid; onClicked: Ui.toggle("power") }
                }
            }
        }
    }

    // ---------- рамка: резерв места по трём краям ----------
    component Spacer: PanelWindow {
        color: "transparent"
        implicitWidth: Theme.frameW
        implicitHeight: Theme.frameW
        mask: Region {}
    }
    Variants {
        model: Theme.framed ? Quickshell.screens : []
        Scope {
            id: fr
            required property var modelData
            // тонкие полосы рамки — у трёх краёв, где нет бара
            Spacer { screen: fr.modelData; visible: Theme.side !== "top"; anchors { top: true; left: true; right: true } }
            Spacer { screen: fr.modelData; visible: Theme.side !== "bottom"; anchors { bottom: true; left: true; right: true } }
            Spacer { screen: fr.modelData; visible: Theme.side !== "left"; anchors { left: true; top: true; bottom: true } }
            Spacer { screen: fr.modelData; visible: Theme.side !== "right"; anchors { right: true; top: true; bottom: true } }

            // сама рамка со скруглёнными внутренними углами, клики проходят насквозь
            PanelWindow {
                screen: fr.modelData
                anchors { top: true; bottom: true; left: true; right: true }
                margins { left: Theme.barL; right: Theme.barR; top: Theme.barT; bottom: Theme.barB }
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                mask: Region {}
                // в оверлее niri рамка тоже плавно прячется
                property real ovAlpha: Niri.overviewOpen ? 0 : 1
                Behavior on ovAlpha { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                contentItem.opacity: ovAlpha
                Rectangle {
                    anchors {
                        fill: parent
                        leftMargin: -60 - (Theme.side === "left" ? Theme.frameW : 0)
                        rightMargin: -60 - (Theme.side === "right" ? Theme.frameW : 0)
                        topMargin: -60 - (Theme.side === "top" ? Theme.frameW : 0)
                        bottomMargin: -60 - (Theme.side === "bottom" ? Theme.frameW : 0)
                    }
                    color: "transparent"
                    border.width: 60 + Theme.frameW
                    border.color: Theme.frame
                    radius: 60 + Theme.frameW + Theme.radius
                }
            }
        }
    }
}
