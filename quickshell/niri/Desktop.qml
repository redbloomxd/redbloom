import Quickshell
import Quickshell.Wayland
import QtQuick

// точечные виджеты на рабочем столе (только тема Nothing)
PanelWindow {
    id: win
    visible: Theme.nothing && Settings.cfg.desktopWidgets
    WlrLayershell.layer: WlrLayer.Bottom
    exclusionMode: ExclusionMode.Ignore

    readonly property string corner: Settings.cfg.deskCorner
    readonly property bool atTop: corner[0] === "t"
    readonly property bool atLeft: corner[1] === "l"
    readonly property real sc: Settings.cfg.deskScale
    readonly property bool round: Settings.cfg.deskShape === "round"
    readonly property int m: Settings.cfg.deskMargin

    anchors { top: win.atTop; bottom: !win.atTop; left: win.atLeft; right: !win.atLeft }
    margins { top: Theme.topH + win.m; bottom: Theme.frameW + win.m; left: Theme.barW + win.m; right: Theme.frameW + win.m }
    implicitWidth: Math.ceil(360 * sc)
    implicitHeight: Math.max(1, Math.ceil(content.height * sc))
    color: "transparent"
    mask: Region {}

    component Tile: Rectangle {
        color: Qt.alpha(Theme.tile, Settings.cfg.tileOpacity)
        radius: win.round ? 36 : 14
        border.width: 1
        border.color: Theme.hairline
    }
    component Dots: Text {
        id: dt
        // «твинслоп» для текста (Fun → двигать весь текст)
        readonly property bool fxOn: visible && Settings.cfg.cookieTweenText
        transform: [
            Rotation {
                origin.x: dt.width / 2; origin.y: dt.height / 2
                angle: (dt.fxOn && Settings.cfg.cookieBob) ? Settings.bobAngle * 0.4 * Settings.cfg.cookieTextAmount : 0
            },
            Translate { y: (dt.fxOn && Settings.cfg.cookieBob) ? Settings.bobY * Settings.cfg.cookieTextAmount : 0 },
            Scale {
                origin.x: dt.width / 2; origin.y: dt.height / 2
                xScale: (dt.fxOn && Settings.cfg.cookieTween) ? 1 + Settings.tweenS * 0.6 * Settings.cfg.cookieTextAmount : 1
                yScale: (dt.fxOn && Settings.cfg.cookieTween) ? 1 - Settings.tweenS * 0.5 * Settings.cfg.cookieTextAmount : 1
            }
        ]
        font.family: "JetBrains Mono"
        font.weight: Font.Medium
        font.letterSpacing: 1.5
        font.capitalization: Font.AllUppercase
        color: Theme.fg
    }
    property bool colon: true
    Timer { interval: 1000; running: win.visible && Settings.cfg.clockBlink; repeat: true; onTriggered: win.colon = !win.colon }
    Timer { interval: 600000; running: win.visible; repeat: true; triggeredOnStart: true; onTriggered: Weather.refresh() }

    Column {
        id: content
        width: 360
        spacing: 12
        scale: win.sc
        transformOrigin: win.atTop ? (win.atLeft ? Item.TopLeft : Item.TopRight) : (win.atLeft ? Item.BottomLeft : Item.BottomRight)

        // большие часы
        Tile {
            visible: Settings.cfg.deskClock
            width: 360; height: 180
            Num { anchors.centerIn: parent; text: Qt.formatDateTime(Clock.date, Theme.hhmm); pixelSize: 110; color: Theme.fg; colonOn: !Settings.cfg.clockBlink || win.colon }
            Rectangle { x: parent.width - 36; y: 24; width: 12; height: 12; radius: 6 * Theme.dotRound; color: Theme.danger }
        }

        Row {
            visible: Settings.cfg.deskDial || Settings.cfg.deskWeather
            spacing: 12

            // циферблат из точек
            Tile {
                visible: Settings.cfg.deskDial
                width: 174; height: 174; radius: win.round ? 87 : 22
                Canvas {
                    id: dial
                    anchors.fill: parent
                    readonly property date now: Clock.date
                    readonly property color ink: Theme.fg
                    readonly property color hot: Theme.danger
                    readonly property color mute: Theme.faint
                    onNowChanged: requestPaint()
                    onInkChanged: requestPaint()
                    onHotChanged: requestPaint()
                    onMuteChanged: requestPaint()
                    onPaint: {
                        const g = getContext("2d"), c = width / 2
                        g.reset()
                        function dot(a, r, s, col) {
                            g.fillStyle = col; g.beginPath()
                            g.arc(c + r * Math.sin(a), c - r * Math.cos(a), s, 0, Math.PI * 2); g.fill()
                        }
                        for (let i = 0; i < 12; i++) dot(i / 12 * Math.PI * 2, c - 16, 2.5, mute)
                        const m = now.getMinutes(), h = now.getHours() % 12 + m / 60
                        for (let r = 0; r <= 40; r += 8) dot(h / 12 * Math.PI * 2, r, 4, ink)
                        for (let r = 8; r <= 64; r += 8) dot(m / 60 * Math.PI * 2, r, 2.8, ink)
                        dot(0, 0, 5, hot)
                    }
                }
            }

            // погода
            Tile {
                visible: Settings.cfg.deskWeather
                width: 174; height: 174; radius: win.round ? 87 : 22
                Column {
                    anchors.centerIn: parent
                    Num { text: Weather.temp + "°"; pixelSize: 80; color: Theme.fg; anchors.horizontalCenter: parent.horizontalCenter }
                    Dots { text: Weather.city; font.pixelSize: 12; color: Theme.dim; topPadding: 10; anchors.horizontalCenter: parent.horizontalCenter }
                }
            }
        }

        // дата и нагрузка
        Tile {
            visible: Settings.cfg.deskStats || Settings.cfg.deskDate
            width: 360
            height: stat.implicitHeight + 44
            Column {
                id: stat
                x: 22; y: 22
                width: parent.width - 44
                spacing: 10
                Dots { visible: Settings.cfg.deskDate; text: Qt.locale("ru_RU").toString(Clock.date, "dddd, d MMMM"); font.pixelSize: 15 }
                Repeater {
                    model: Settings.cfg.deskStats ? [["CPU", Stats.cpu, Settings.cfg.deskCpu], ["GPU", Stats.gpuUtil, Settings.cfg.deskGpu], ["RAM", Stats.ram, Settings.cfg.deskRam]] : []
                    delegate: Row {
                        id: line
                        required property var modelData
                        visible: modelData[2]
                        spacing: 5
                        Dots { text: line.modelData[0]; width: 48; font.pixelSize: 12; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                        Repeater {
                            model: 20
                            delegate: Rectangle {
                                required property int index
                                width: 8; height: 8; radius: 4 * Theme.dotRound
                                anchors.verticalCenter: parent.verticalCenter
                                color: index < Math.round(line.modelData[1] / 5) ? (index >= 16 ? Theme.danger : Theme.fg) : Theme.dotOff
                            }
                        }
                    }
                }
            }
        }
    }
}
