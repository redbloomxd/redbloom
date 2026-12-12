pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    property alias cfg: adapter

    // общий угол вращения для иконок и декора (одна анимация на весь шелл)
    property real spinAngle: 0
    property real spinPhase: 0
    // крутится ли что-то сейчас: любой из трёх режимов включает вращение, «только под музыку» ещё и ждёт плеер
    readonly property bool spinActive: (adapter.spinning || adapter.spinOnlyMusic || adapter.spinReact) && (!adapter.spinOnlyMusic || Media.playing)
    // обновляем угол ~30 раз в секунду, а не на каждый кадр: 45°/с при ×1.0 (оборот за 8 с)
    // уровень системного звука (0..1) и «удар» на бите; захват идёт только пока вращение реагирует на музыку
    property real audioLevel: 0
    property real audioAvg: 0
    property real kick: 0
    Process {
        running: root.spinActive && adapter.spinReact
        command: ["python3", Quickshell.shellPath("scripts/audiolevel.py")]
        stdout: SplitParser { onRead: d => root.audioLevel = parseFloat(d) || 0 }
        onRunningChanged: if (!running) { root.audioLevel = 0; root.audioAvg = 0; root.kick = 0 }
    }
    FrameAnimation {
        running: root.spinActive
        property real acc: 0
        onTriggered: {
            acc += frameTime
            if (acc < 1 / 30) return
            let k = 1, amp = 25
            if (adapter.spinReact) {
                const lv = root.audioLevel
                if (lv - root.audioAvg > 0.18) root.kick = 1                       // резкий скачок громкости = бит
                root.audioAvg += (lv - root.audioAvg) * Math.min(1, acc * 1.5)      // среднее за ~0.7 с
                root.kick = Math.max(0, root.kick - acc * 3.5)                      // удар затухает ~0.3 с
                k = 0.2 + lv * 1.6 + root.kick * 3                                  // громче и на бит = быстрее
                amp = 10 + 25 * Math.min(1, lv + root.kick * 0.8)
            }
            const p = (((root.spinPhase + acc * 45 * adapter.spinSpeed * adapter.spinDir * k) % 360) + 360) % 360
            root.spinPhase = p
            // качание: плавно туда-сюда (амплитуда растёт с громкостью, если включена реакция)
            root.spinAngle = adapter.spinMode === "sway" ? Math.sin(p * Math.PI / 180) * amp : p
            acc = 0
        }
    }

    FileView {
        path: Quickshell.shellPath("settings.json")
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }

        adapter: JsonAdapter {
            id: adapter
            property string uiTheme: "material"
            property bool dynamicColors: true
            property string variant: "tonalspot"
            property string barStyle: "top"
            property string wallpaper: ""
            property string accent: "#c4b5fd"
            property real barOpacity: 0.96
            property int barRadius: 24

            // общие для всех тем
            property int cardRadius: -1          // -1 = авто (24 у Nothing, 32 у Material)
            property string borders: "auto"      // auto | on | off
            property string uiFont: ""           // "" = авто
            property real animSpeed: 1.0
            property bool spinning: false        // вращать иконки и декор
            property real spinSpeed: 1.0
            property string spinMode: "spin"     // spin | sway
            property int spinDir: 1              // 1 по часовой, -1 против
            property bool spinOnlyMusic: false   // двигаться только пока играет музыка
            property bool spinReact: false       // реагировать на громкость и биты звука
            property int cookieLobes: 0          // 0 = как задумано, иначе 3..16 у всех печенек
            property real cookieWobble: 1.0      // множитель глубины волн (0 = круги)
            property real iconScale: 1.0
            // только Nothing
            property string nothingAccent: "#d71921"
            property bool dotMatrix: true
            property bool dotGrid: true
            property bool clockBlink: true
            property bool desktopWidgets: true
            property string nothingTone: "black"   // black | graphite | white
            property string dotShape: "round"      // round | square
            property real dotScale: 1.0
            property bool dotOffVisible: true
            property int dotSpacing: 11
            property int gridStep: 12
            property real gridAlpha: 1.0

            // общие
            property bool clock24: true
            property int barSize: 56
            property int frameThickness: 10
            property int workspaceCount: 12
            property string toastPos: "br"         // br | tr | bl | tl
            property int toastWidth: 360

            // рабочий стол (Nothing)
            property string deskCorner: "tl"       // tl | tr | bl | br
            property string deskShape: "round"     // round | square
            property real deskScale: 1.0
            property int deskMargin: 40
            property real tileOpacity: 1.0
            property bool deskClock: true
            property bool deskDial: true
            property bool deskWeather: true
            property bool deskStats: true
            property bool deskDate: true
            property bool deskCpu: true
            property bool deskGpu: true
            property bool deskRam: true

            property bool showWorkspaces: true
            property bool showWindow: true
            property bool showMedia: true
            property bool showStats: true
            property bool showTray: true
            property bool showLayout: true
            property bool showNetwork: true
            property bool showBluetooth: true
            property bool showVolume: true
            property bool showNotifs: true
            property bool showClock: true
            property bool showSettings: true
            property bool showPower: true
            property bool showCapture: true      // кнопка скриншота/записи в баре
            property int capDelay: 0             // задержка перед снимком/записью, с
            property bool capAudio: false        // писать звук системы вместе с видео
            property string capMode: "shot"      // shot | rec — режим панели захвата
        }
    }
}
