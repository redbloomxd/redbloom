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
        running: (root.spinActive && adapter.spinReact) || adapter.cookieReact || adapter.cookieBob || adapter.cookieTween
        command: ["python3", Quickshell.shellPath("scripts/audiolevel.py")]
        stdout: SplitParser { onRead: d => root.audioLevel = parseFloat(d) || 0 }
        onRunningChanged: if (!running) { root.audioLevel = 0; root.audioAvg = 0; root.kick = 0; root.wAvg = 0; root.wKick = 0; root.wobbleBoost = 0; root.bAvg = 0 }
    }
    // «качание головой»: печеньки кивают на каждый бит (пружина с затуханием), слегка подпрыгивая
    property real bobAngle: 0
    property real bobVel: 0
    property real bobY: 0
    property real bobYVel: 0
    property real bobDir: 1
    property real bAvg: 0
    property real bSince: 1
    // «твинслоп»: резиновое сжатие и растяжение на каждый удар (пружина с овершутом)
    property real tweenS: 0
    property real tweenVel: 0
    property real tweenDir: 1
    Timer {
        interval: 25; repeat: true
        running: adapter.cookieBob || adapter.cookieTween
        property real last: 0
        onTriggered: {
            const now = Date.now()
            const acc = last ? Math.min((now - last) / 1000, 0.1) : 0.025
            last = now
            const dt = Math.min(acc, 0.05)
            const lv = root.audioLevel
            root.bAvg += (lv - root.bAvg) * Math.min(1, dt * 1.5)
            root.bSince += dt
            const ph = adapter.cookiePhonk
            const beat = (lv - root.bAvg > (ph ? 0.11 : 0.18)) && root.bSince > (ph ? 0.12 : 0.18)   // резкий скачок громкости = бит
            const steady = lv > 0.2 && root.bSince > 0.55                // ровный звук без ударов: кивает в своём ритме
            if (beat || steady) {
                root.bSince = 0
                root.bobDir = -root.bobDir                                // каждый бит в другую сторону
                if (adapter.cookieBob) {
                    const f = (0.5 + Math.min(1, lv) * 0.5) * adapter.cookieBobAmount * (ph ? 1.25 : 1)
                    root.bobVel += root.bobDir * 480 * f
                    root.bobYVel -= 200 * f
                }
                if (adapter.cookieTween) {
                    root.tweenDir = beat ? -root.tweenDir : root.tweenDir   // удары чередуют «сплющить» и «вытянуть»
                    root.tweenVel += root.tweenDir * (ph ? 12 : 8) * (0.5 + Math.min(1, lv) * 0.5) * adapter.cookieTweenAmount
                }
            }
            if (Math.abs(root.tweenS) + Math.abs(root.tweenVel) > 0.02 || Math.abs(root.bobAngle) + Math.abs(root.bobY) > 0.15 || Math.abs(root.bobVel) + Math.abs(root.bobYVel) > 2) {
                root.tweenVel += ((ph ? -430 : -230) * root.tweenS - (ph ? 15 : 8) * root.tweenVel) * dt
                root.tweenS = Math.max(-0.8, Math.min(0.8, root.tweenS + root.tweenVel * dt))
                root.bobVel += ((ph ? -320 : -170) * root.bobAngle - (ph ? 17 : 11) * root.bobVel) * dt
                root.bobAngle = Math.max(-60, Math.min(60, root.bobAngle + root.bobVel * dt))
                root.bobYVel += ((ph ? -520 : -300) * root.bobY - (ph ? 22 : 16) * root.bobYVel) * dt
                root.bobY += root.bobYVel * dt
            } else if (root.tweenS || root.bobAngle || root.bobY) {
                root.tweenS = 0; root.tweenVel = 0; root.bobAngle = 0; root.bobVel = 0; root.bobY = 0; root.bobYVel = 0
            }
        }
        onRunningChanged: if (!running) { root.bobAngle = 0; root.bobVel = 0; root.bobY = 0; root.bobYVel = 0; root.tweenS = 0; root.tweenVel = 0 }
    }
    // волнистость печенек под звук: 0..1, растёт с громкостью и «бьёт» на бите
    property real wobbleBoost: 0
    property real wAvg: 0
    property real wKick: 0
    Timer {
        interval: 33; repeat: true
        running: adapter.cookieReact
        property real last: 0
        onTriggered: {
            const now = Date.now()
            const acc = last ? Math.min((now - last) / 1000, 0.1) : 0.033
            last = now
            const lv = root.audioLevel
            if (lv - root.wAvg > 0.18) root.wKick = 1
            root.wAvg += (lv - root.wAvg) * Math.min(1, acc * 1.5)
            root.wKick = Math.max(0, root.wKick - acc * 3.5)
            root.wobbleBoost = Math.round(Math.min(1, lv * 0.7 + root.wKick * 0.8) * 25) / 25   // шаг 0.04: меньше перерисовок волн
        }
        onRunningChanged: if (!running) root.wobbleBoost = 0
    }
    Timer {
        interval: 33; repeat: true
        running: root.spinActive
        property real last: 0
        onTriggered: {
            const now = Date.now()
            const acc = last ? Math.min((now - last) / 1000, 0.1) : 0.033
            last = now
            let k = 1, amp = 25
            if (adapter.spinReact) {
                const lv = root.audioLevel
                if (lv - root.audioAvg > 0.18) root.kick = 1                       // резкий скачок громкости = бит
                root.audioAvg += (lv - root.audioAvg) * Math.min(1, acc * 1.5)      // среднее за ~0.7 с
                root.kick = Math.max(0, root.kick - acc * 3.5)                      // удар затухает ~0.3 с
                k = (adapter.spinning ? 0.2 : 0) + lv * 1.6 + root.kick * 3                                  // громче и на бит = быстрее
                amp = 10 + 25 * Math.min(1, lv + root.kick * 0.8)
            }
            const p = (((root.spinPhase + acc * 45 * adapter.spinSpeed * adapter.spinDir * k) % 360) + 360) % 360
            root.spinPhase = p
            // качание: плавно туда-сюда (амплитуда растёт с громкостью, если включена реакция)
            root.spinAngle = adapter.spinMode === "sway" ? Math.sin(p * Math.PI / 180) * amp : p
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
            property bool autoRestartApps: false // перезапускать приложения после смены цветов
            property string variant: "tonalspot"
            property string barStyle: "top"
            property string frameSide: "left"    // сторона бара в стиле «рамка»: left | right | top | bottom
            property string wallpaper: ""
            property string accent: "#c4b5fd"
            property real barOpacity: 0.96
            property int barRadius: 24

            // общие для всех тем
            property int cardRadius: -1          // -1 = авто (24 у Nothing, 32 у Material)
            property string borders: "auto"      // auto | on | off
            property string uiFont: ""           // "" = авто
            property string lang: "ru"
            property real animSpeed: 1.0
            property bool spinning: false        // вращать иконки и декор
            property real spinSpeed: 1.0
            property string spinMode: "spin"     // spin | sway
            property int spinDir: 1              // 1 по часовой, -1 против
            property bool spinOnlyMusic: false   // двигаться только пока играет музыка
            property bool spinReact: false       // реагировать на громкость и биты звука
            property int cookieLobes: 0          // 0 = как задумано, иначе 3..16 у всех печенек
            property real cookieWobble: 1.0      // множитель глубины волн (0 = круги)
            property bool cookieReact: false     // волны печенек усиливаются под звук и биты
            property real cookieReactAmount: 1.0 // сила этого эффекта
            property bool cookieBob: false       // печеньки качают головой под музыку
            property real cookieBobAmount: 1.0   // сила качания
            property bool cookieTween: false     // «твинслоп»: резиновое сжатие и растяжение на бит
            property real cookieTweenAmount: 1.0 // сила растяжения
            property bool cookieTweenText: false // двигать и текст по всему шеллу
            property bool cookieTweenAll: false  // двигать все иконки в лаунчере, не только выбранную
            property real cookieTextAmount: 1.0  // сила эффекта на тексте
            property bool cookiePhonk: false     // «фонк»: резкий удар, тугая пружина, чувствительнее к ритму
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
