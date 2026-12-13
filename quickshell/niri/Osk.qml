import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// Экранная клавиатура в стиле Gboard. Координаты взяты со скриншотов шириной 1080
Scope {
    id: root
    property bool shown: false
    property string page: "letters"   // letters | symbols | menu | emoji | edit
    property int menuPage: 0
    property int shift: 0             // 0 нет, 1 на одну букву, 2 капс
    property double shiftAt: 0
    property bool floating: false
    property int sizeStep: 1
    property int side: 1              // режим закрепления: 0 слева, 1 центр, 2 справа
    property real dx: 0
    property real dy: 0
    readonly property bool ru: Niri.layoutName === "RU"
    // растягивается под экран: ширина по дисплею, высота долей от него
    readonly property real kbW: win.width * (floating ? 0.55 : (side === 1 ? 1 : 0.6))
    readonly property real kbH: (win.screen ? win.screen.height : 1080) * [0.32, 0.4, 0.48][sizeStep]
    readonly property real k: kbH / 843       // шрифты, скругления, всё по вертикали
    readonly property real kx: kbW / 1080     // раскладка по горизонтали

    readonly property color cBg: Theme.glassBase
    readonly property color cKey: Qt.lighter(Theme.track, 1.15)
    readonly property color cSpecial: Theme.accentSoft
    readonly property color cInk: Theme.inkAccentContainer

    // ---------- перевод: клавиши пишут в поле, перевод сразу появляется в приложении ----------
    property bool translating: false
    property string source: ""
    property string from: "ru"
    property string target: "ja"
    property string picking: ""          // "from" | "to": открыт список языков
    property var recent: ["ja", "uz", "ru", "en"]
    property string applied: ""          // что из перевода уже вставлено в приложение
    property string asked: ""
    property bool finishing: false
    readonly property real extra: translating ? 222 * k : 0
    readonly property var langs: "az Азербайджанский|ay Аймара|ak Акан|sq Албанский|am Амхарский|en Английский|ar Арабский|hy Армянский|as Ассамский|af Африкаанс|bm Бамбара|eu Баскский|be Белорусский|bn Бенгальский|my Бирманский|bg Болгарский|bs Боснийский|bho Бходжпури|cy Валлийский|hu Венгерский|vi Вьетнамский|haw Гавайский|gl Галисийский|el Греческий|ka Грузинский|gn Гуарани|gu Гуджарати|da Данский|zu Зулу|iw Иврит|ig Игбо|yi Идиш|id Индонезийский|ga Ирландский|is Исландский|es Испанский|it Итальянский|yo Йоруба|kk Казахский|kn Каннада|ca Каталанский|qu Кечуа|ky Киргизский|zh-CN Китайский (упрощ.)|zh-TW Китайский (традиц.)|ko Корейский|co Корсиканский|ht Креольский (Гаити)|ku Курдский|km Кхмерский|xh Коса|lo Лаосский|la Латинский|lv Латышский|ln Лингала|lt Литовский|lb Люксембургский|mk Македонский|mg Малагасийский|ms Малайский|ml Малаялам|mt Мальтийский|mi Маори|mr Маратхи|mn Монгольский|de Немецкий|ne Непальский|nl Нидерландский|no Норвежский|or Ория|pa Панджаби|fa Персидский|pl Польский|pt Португальский|ps Пушту|rw Руанда|ro Румынский|ru Русский|sm Самоанский|sa Санскрит|sr Сербский|st Сесото|si Сингальский|sd Синдхи|sk Словацкий|sl Словенский|so Сомалийский|sw Суахили|su Сунданский|tl Тагальский|tg Таджикский|th Тайский|ta Тамильский|tt Татарский|te Телугу|tr Турецкий|tk Туркменский|uz Узбекский|ug Уйгурский|uk Украинский|ur Урду|fi Финский|fr Французский|fy Фризский|ha Хауса|hi Хинди|hmn Хмонг|hr Хорватский|ny Чева|cs Чешский|sv Шведский|sn Шона|gd Шотландский (гэльский)|ee Эве|eo Эсперанто|et Эстонский|jw Яванский|ja Японский".split("|").map(x => ({ code: x.slice(0, x.indexOf(" ")), name: x.slice(x.indexOf(" ") + 1) }))
    function langName(c) { const l = langs.find(x => x.code === c); return l ? l.name : c }

    onSourceChanged: {
        if (!translating) return
        if (source.trim() === "") { debounce.stop(); apply("") }
        else debounce.restart()
    }
    onShownChanged: if (!shown) finish()

    function choose(code) {
        if (picking === "from") { if (code === target) target = from; from = code }
        else { if (code === from) from = target; target = code }
        recent = [code].concat(recent.filter(c => c !== code)).slice(0, 4)
        picking = ""
        debounce.restart()
    }
    function swap() { const t = from; from = target; target = t; debounce.restart() }

    // меняем в приложении только хвост, который отличается
    function apply(text) {
        const a = Array.from(applied), b = Array.from(text)
        let same = 0
        while (same < a.length && same < b.length && a[same] === b[same]) same++
        for (let i = a.length; i > same; i--) helper.write("k 14 -\n")
        if (b.length > same) helper.write("t " + b.slice(same).join("") + "\n")
        applied = text
    }
    function finish() {
        translating = false      // раньше очистки, иначе сотрёт вставленное
        finishing = false; picking = ""; applied = ""; source = ""
        debounce.stop()
    }
    function commit() {
        if (source.trim() === "" || asked === from + "|" + target + "|" + source && !curl.running) finish()
        else { finishing = true; debounce.stop(); translate() }
    }
    function translate() {
        const q = source.trim()
        if (!translating || q === "" || curl.running) return
        asked = from + "|" + target + "|" + source
        curl.command = ["curl", "-s", "--max-time", "6", "-G", "https://translate.googleapis.com/translate_a/single",
                        "--data", "client=gtx&dt=t", "--data", "sl=" + from, "--data", "tl=" + target, "--data-urlencode", "q=" + q]
        curl.running = true
    }
    // команду клавиши превращаем обратно в символ
    function toSource(line) {
        const p = line.split(" "), code = Number(p[1]), mods = p[2] || ""
        if (p[0] === "t") { source += line.slice(2); return true }
        if (mods.indexOf("c") >= 0) return false
        if (code === 14) source = Array.from(source).slice(0, -1).join("")
        else if (code === 28) commit()
        else if (code === 57) source += " "
        else if (p[0] === "u") {
            const s = symbols.find(x => x.code === code && (x.mods || "-") === mods)
            if (s) source += s.t
            else if (code >= 2 && code <= 11) source += digits[code - 2]
        }
        else if (ru && code === 53) source += mods === "s" ? "," : "."
        else if (!ru && (code === 51 || code === 52)) source += code === 51 ? "," : "."
        else {
            const l = letters.find(x => x.code === code)
            const ch = ru && code === 27 ? "ъ" : ru && code === 41 ? "ё" : l ? l.t : ""
            source += mods === "s" ? ch.toUpperCase() : ch
        }
        return true
    }
    function send(line) {
        if (translating && toSource(line)) return
        helper.write(line + "\n")
    }

    Timer { id: debounce; interval: 450; onTriggered: root.translate() }
    Process {
        id: curl
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.translating || root.source.trim() === "") return
                if (root.asked !== root.from + "|" + root.target + "|" + root.source) { debounce.restart(); return }
                try { root.apply(JSON.parse(text)[0].map(x => x[0]).join("").replace(/\n/g, " ")) } catch (e) {}
                if (root.finishing) root.finish()
            }
        }
    }
    function typeKey(code, mods) {
        send("k " + code + " " + (shift ? "s" : (mods || "-")))
        if (shift === 1) shift = 0
    }
    function pressShift() {
        const t = Date.now()
        shift = shift === 0 ? 1 : (shift === 1 && t - shiftAt < 350 ? 2 : 0)
        shiftAt = t
    }
    function nextLang() { Quickshell.execDetached(["niri", "msg", "action", "switch-layout", "next"]) }

    function row(chars, codes, x, w, pitch, y, hints) {
        return chars.split("").map((c, i) => ({ t: c, code: codes[i], x: x + i * pitch, y: y, w: w, hint: hints ? hints[i] : "" }))
    }
    readonly property var digits: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    readonly property var letters: ru
        ? row("йцукенгшщзх", [16,17,18,19,20,21,22,23,24,25,26], 10, 87, 97.2, 91, digits)
          .concat(row("фывапролджэ", [30,31,32,33,34,35,36,37,38,39,40], 10, 87, 97.2, 248))
          .concat(row("ячсмитьбю", [44,45,46,47,48,49,50,51,52], 129, 82, 92.25, 406))
        : row("qwertyuiop", [16,17,18,19,20,21,22,23,24,25], 10, 95, 107.1, 91, digits)
          .concat(row("asdfghjkl", [30,31,32,33,34,35,36,37,38], 64, 95, 107.1, 248))
          .concat(row("zxcvbnm", [44,45,46,47,48,49,50], 170, 95, 107.1, 406))
    // символы всегда набираются в US: "s" значит с шифтом
    readonly property var symbols: row("1234567890", [2,3,4,5,6,7,8,9,10,11], 10, 95, 107.1, 91)
        .concat([["@",3,"s"],["#",4,"s"],["$",5,"s"],["_",12,"s"],["&",8,"s"],["-",12,"-"],["+",13,"s"],["(",10,"s"],[")",11,"s"],["/",53,"-"]]
            .map((a, i) => ({ t: a[0], code: a[1], mods: a[2], x: 10 + i * 107.1, y: 248, w: 95 })))
        .concat([["*",9,"s"],["\"",40,"s"],["'",40,"-"],[":",39,"s"],[";",39,"-"],["!",2,"s"],["?",53,"s"],["=",13,"-"],["%",6,"s"],["\\",43,"-"]]
            .map((a, i) => ({ t: a[0], code: a[1], mods: a[2], x: 10 + i * 107.1, y: 406, w: i === 9 ? 0 : 82 })))
        .filter(s => s.w > 0)

    readonly property var menus: [
        [ { i: "palette", t: "Тема", more: true, a: "theme" }, { i: "sticker", t: "Стикер", more: true },
          { i: "gif_box", t: "GIF-изображение", more: true }, { i: "mood", t: "Эмодзи", more: true, a: "emoji" },
          { i: "back_hand", t: "Режим закрепления", a: "side" }, { i: "text_select_move_forward_character", t: "Изменение текста", more: true, a: "edit" },
          { i: "share", t: "Рассказать о Gboard" }, { i: "resize", t: "Изменить размер", a: "size" } ],
        [ { i: "keyboard", t: "Плавающий режим", a: "float" }, { i: "undo", t: "Отменить", a: "undo" },
          { i: "language", t: "Следующий язык", a: "lang" }, { i: "password", t: "Автозаполнение" },
          { i: "feedback", t: "Оставить отзыв", more: true } ]
    ]
    function menu(a) {
        if (a === "theme") Ui.toggle("settings")
        else if (a === "emoji") page = "emoji"
        else if (a === "edit") page = "edit"
        else if (a === "side") { side = (side + 1) % 3; floating = false; page = "letters" }
        else if (a === "size") { sizeStep = (sizeStep + 1) % 3 }
        else if (a === "float") { floating = !floating; dx = 0; dy = 0; page = "letters" }
        else if (a === "undo") send("u 44 c")
        else if (a === "lang") { nextLang(); page = "letters" }
    }

    Process {
        id: helper
        running: root.shown
        stdinEnabled: true
        command: ["python3", Quickshell.shellPath("scripts/osktype.py")]
    }

    IpcHandler {
        target: "osk"
        function toggle(): void { root.shown = !root.shown; root.page = "letters" }
    }

    // ---------- детали ----------
    component Glyph: Text {
        property real s: 46
        font.family: "Material Symbols Rounded"
        font.pixelSize: s * root.k
        color: root.cInk
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    component Label: Text {
        property real s: 46
        font.family: Theme.font
        font.pixelSize: s * root.k
        font.weight: Font.DemiBold
        color: root.cInk
    }
    component Key: Rectangle {
        id: key
        property real px
        property real py
        property real pw
        property real ph: 132
        property color bg: root.cKey
        property bool repeat: false
        property bool holdable: false
        property bool held: false
        signal tapped()
        signal longPressed()
        x: px * root.kx; y: py * root.k; width: pw * root.kx; height: ph * root.k
        radius: 16 * root.k
        color: m.pressed ? Qt.lighter(bg, 1.45) : bg
        MouseArea {
            id: m
            anchors.fill: parent
            onPressed: { key.held = false; if (key.repeat) key.tapped(); if (key.repeat || key.holdable) hold.restart() }
            onReleased: { hold.stop(); rep.stop(); if (!key.repeat && !key.held && containsMouse) key.tapped() }
            onCanceled: { hold.stop(); rep.stop() }
        }
        Timer { id: hold; interval: 380; onTriggered: { key.held = true; if (key.repeat) rep.start(); else key.longPressed() } }
        Timer { id: rep; interval: 50; repeat: true; onTriggered: key.tapped() }
    }
    component Tool: Item {
        property real cx
        property string icon
        property bool circle: false
        property color bg: "transparent"
        signal tapped()
        x: cx * root.kx - 36 * root.k; y: 0; width: 72 * root.k; height: 72 * root.k
        Rectangle { anchors.fill: parent; radius: width / 2; color: tm.pressed ? Qt.lighter(root.cKey, 1.45) : parent.bg }
        Glyph { anchors.centerIn: parent; text: parent.icon }
        MouseArea { id: tm; anchors.fill: parent; onClicked: parent.tapped() }
    }

    PanelWindow {
        id: win
        visible: root.shown
        anchors { bottom: true; left: true; right: true; top: root.floating }
        implicitHeight: kb.height
        exclusiveZone: root.floating ? 0 : kb.height
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None   // фокус остаётся в приложении
        mask: Region { item: kb }

        Rectangle {
            id: kb
            width: root.kbW
            height: root.kbH + root.extra
            x: (win.width - width) * (root.side / 2) + root.dx
            y: win.height - height + root.dy
            color: root.cBg
            radius: root.floating ? 32 * root.k : 0
            MouseArea { anchors.fill: parent }

          Item {
            y: root.extra; width: parent.width; height: root.kbH

            // ---------- верхняя панель ----------
            Tool {
                cx: 47
                icon: root.page === "letters" ? "grid_view" : "close"
                circle: true
                bg: root.page === "letters" ? "transparent" : root.cSpecial
                onTapped: root.page = root.page === "letters" ? "menu" : "letters"
            }
            Tool { cx: 294; icon: "assignment"; onTapped: Ui.toggle("clipboard") }
            Tool { cx: 539; icon: "g_translate"; onTapped: { if (root.translating) root.finish(); else { root.translating = true; root.page = "letters" } } }
            Tool { cx: 785; icon: "settings"; onTapped: Ui.toggle("settings") }
            Tool { cx: 1031; icon: "mic"; bg: root.cKey }

            // ---------- шапка перевода, как в Gboard ----------
            Item {
                visible: root.translating
                y: -root.extra; width: parent.width; height: root.extra

                component LangPill: Rectangle {
                    property alias text: t.text
                    signal tapped()
                    y: 20 * root.k; height: 64 * root.k; width: t.implicitWidth + 70 * root.k
                    radius: height / 2
                    color: lm.pressed ? Qt.lighter(root.cSpecial, 1.45) : Theme.accentContainer
                    Label { id: t; anchors.centerIn: parent; s: 27 }
                    MouseArea { id: lm; anchors.fill: parent; onClicked: parent.tapped() }
                }
                Tool { cx: 47; y: 16 * root.k; icon: "arrow_back"; bg: root.cKey; onTapped: root.finish() }
                LangPill { x: swapBtn.x - width - 14 * root.k; text: root.langName(root.from); onTapped: root.picking = "from" }
                Tool { id: swapBtn; cx: 535; y: 16 * root.k; icon: "swap_horiz"; onTapped: root.swap() }
                LangPill { x: swapBtn.x + swapBtn.width + 14 * root.k; text: root.langName(root.target); onTapped: root.picking = "to" }

                Rectangle {
                    x: 12 * root.kx; y: 116 * root.k; width: 1056 * root.kx; height: 76 * root.k
                    radius: height / 2; color: "black"
                    border.width: 2; border.color: Theme.accent
                    Label {
                        anchors { left: parent.left; right: parent.right; leftMargin: 34 * root.k; rightMargin: 34 * root.k; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideLeft; s: 27
                        text: root.source === "" ? "Введите текст для перевода" : root.source + "|"
                        opacity: root.source === "" ? 0.45 : 1
                    }
                }
            }
            Rectangle {   // подсветка кнопки перевода
                visible: root.translating
                x: 539 * root.kx - width / 2; y: 1; width: 122 * root.k; height: 56 * root.k
                radius: height / 2; color: Qt.alpha(Theme.accent, 0.35)
            }

            // ---------- буквы и символы ----------
            Item {
                visible: root.page === "letters" || root.page === "symbols"
                anchors.fill: parent

                Repeater {
                    model: root.page === "symbols" ? root.symbols : root.letters
                    delegate: Key {
                        id: letter
                        required property var modelData
                        readonly property bool sym: root.page === "symbols"
                        px: modelData.x; py: modelData.y; pw: modelData.w
                        holdable: !sym
                        onTapped: sym ? root.send("u " + modelData.code + " " + (modelData.mods || "-")) : root.typeKey(modelData.code)
                        onLongPressed: {
                            const c = modelData.code
                            if (root.ru && c === 20) root.typeKey(41)   // е -> ё
                            else if (modelData.hint) root.send("u " + (modelData.hint === "0" ? 11 : Number(modelData.hint) + 1) + " -")
                            else if (root.ru && c === 50) root.send("k 27 -")   // ь -> ъ
                            else root.typeKey(c)
                        }
                        Label { anchors.centerIn: parent; text: root.shift && !letter.sym ? letter.modelData.t.toUpperCase() : letter.modelData.t }
                        Label { visible: !!letter.modelData.hint; anchors { right: parent.right; top: parent.top; rightMargin: 6 * root.k; topMargin: 4 * root.k } text: letter.modelData.hint || ""; s: 24; opacity: 0.7 }
                    }
                }

                Key {
                    visible: root.page === "letters"
                    px: 10; py: 406; pw: root.ru ? 109 : 148; bg: root.shift ? root.cInk : root.cSpecial
                    onTapped: root.pressShift()
                    Glyph { anchors.centerIn: parent; text: root.shift === 2 ? "keyboard_capslock" : "shift"; color: root.shift ? root.cBg : root.cInk; s: 52 }
                }
                Key {
                    px: root.ru && root.page === "letters" ? 960 : 920; py: 406; pw: root.ru && root.page === "letters" ? 110 : 150
                    bg: root.cSpecial; repeat: true
                    onTapped: root.send("k 14 -")
                    Glyph { anchors.centerIn: parent; text: "backspace"; s: 52 }
                }

                Key {
                    px: 10; py: 564; pw: 148; ph: 133; radius: height / 2; bg: root.cSpecial
                    onTapped: root.page = root.page === "symbols" ? "letters" : "symbols"
                    Label { anchors.centerIn: parent; text: root.page === "symbols" ? (root.ru ? "АБВ" : "ABC") : "?123"; s: 34 }
                }
                Key {
                    px: 170; py: 564; pw: 95; ph: 133; bg: root.cSpecial
                    onTapped: root.send(root.ru ? "k 53 s" : "k 51 -")
                    Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 20 * root.k } text: "," }
                }
                Key {
                    px: 277; py: 564; pw: 95; ph: 133
                    onTapped: root.page = "emoji"
                    Glyph { anchors.centerIn: parent; text: "mood" }
                }
                Key {
                    px: 384; py: 564; pw: 417; ph: 133
                    onTapped: root.send("k 57 -")
                    Label { anchors.centerIn: parent; text: root.ru ? "Русский" : "QWERTY"; s: 26 }
                }
                Key {
                    px: 813; py: 564; pw: 95; ph: 133; bg: root.cSpecial
                    onTapped: root.send(root.ru ? "k 53 -" : "k 52 -")
                    Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 20 * root.k } text: "." }
                }
                Key {
                    px: 920; py: 564; pw: 150; ph: 133; radius: height / 2; bg: root.cSpecial
                    onTapped: root.send("k 28 -")
                    Glyph { anchors.centerIn: parent; text: root.translating ? "check" : "keyboard_return"; s: 52 }
                }
            }

            // ---------- меню ----------
            Item {
                visible: root.page === "menu"
                anchors.fill: parent
                Repeater {
                    model: root.menus[root.menuPage]
                    delegate: Key {
                        id: tile
                        required property var modelData
                        required property int index
                        px: index % 2 ? 548 : 50; py: 140 + Math.floor(index / 2) * 130; pw: 481; ph: 114
                        radius: height / 2
                        opacity: modelData.a ? 1 : 0.45   // чего клава пока не умеет
                        onTapped: root.menu(modelData.a)
                        Glyph { x: 40 * root.k; anchors.verticalCenter: parent.verticalCenter; text: tile.modelData.i }
                        Label { x: 118 * root.k; anchors.verticalCenter: parent.verticalCenter; text: tile.modelData.t; s: 26 }
                        Glyph { visible: !!tile.modelData.more; anchors.right: parent.right; anchors.rightMargin: 40 * root.k; anchors.verticalCenter: parent.verticalCenter; text: "chevron_right" }
                    }
                }
                Repeater {
                    model: 2
                    delegate: Rectangle {
                        required property int index
                        x: 540 * root.kx + (index * 26 - 20) * root.k; y: 689 * root.k
                        width: 13 * root.k; height: width; radius: width / 2
                        color: root.cInk; opacity: index === root.menuPage ? 0.55 : 0.25
                        MouseArea { anchors { fill: parent; margins: -10 } onClicked: root.menuPage = parent.index }
                    }
                }
                Rectangle {
                    x: 880 * root.kx; y: 662 * root.k; width: 149 * root.kx; height: 66 * root.k
                    radius: height / 2; color: "transparent"; border.width: 1; border.color: Qt.alpha(root.cInk, 0.45)
                    Glyph { anchors.centerIn: parent; text: "edit"; opacity: 0.5; s: 38 }
                }
                WheelHandler { onWheel: w => root.menuPage = w.angleDelta.y < 0 ? 1 : 0 }
            }

            // ---------- эмодзи ----------
            Grid {
                visible: root.page === "emoji"
                x: 20 * root.kx; y: 110 * root.k
                columns: 8
                Repeater {
                    model: "😀 😂 🤣 😊 😍 🥰 😘 😎 🤔 😐 🙄 😏 😴 🥺 😢 😭 😤 😡 🤯 😱 🥶 🤡 💀 👻 👍 👎 👌 🤝 🙏 👏 💪 🫡 ❤️ 💔 🔥 ✨ 🎉 💯 🍪 🐱".split(" ")
                    delegate: Item {
                        id: emo
                        required property string modelData
                        width: 130 * root.kx; height: 122 * root.k
                        Text { anchors.centerIn: parent; text: emo.modelData; font.pixelSize: 62 * root.k }
                        MouseArea { anchors.fill: parent; onClicked: root.send("t " + emo.modelData) }
                    }
                }
            }

            // ---------- изменение текста ----------
            Item {
                visible: root.page === "edit"
                anchors.fill: parent
                Repeater {
                    model: [ { i: "keyboard_arrow_left", c: "k 105 -", x: 50, y: 270 }, { i: "keyboard_arrow_up", c: "k 103 -", x: 370, y: 140 },
                             { i: "keyboard_arrow_down", c: "k 108 -", x: 370, y: 400 }, { i: "keyboard_arrow_right", c: "k 106 -", x: 690, y: 270 },
                             { i: "first_page", c: "k 102 -", x: 50, y: 530 }, { i: "last_page", c: "k 107 -", x: 690, y: 530 },
                             { i: "select_all", c: "u 30 c", x: 370, y: 270 }, { i: "content_copy", c: "u 46 c", x: 50, y: 660 },
                             { i: "content_paste", c: "u 47 c", x: 370, y: 660 }, { i: "backspace", c: "k 14 -", x: 690, y: 660 } ]
                    delegate: Key {
                        required property var modelData
                        px: modelData.x; py: modelData.y; pw: 300; ph: 114
                        repeat: true
                        onTapped: root.send(modelData.c)
                        Glyph { anchors.centerIn: parent; text: parent.modelData.i }
                    }
                }
            }

            // ---------- низ: свернуть, ручка, язык ----------
            Tool { cx: 119; y: 756 * root.k; icon: "keyboard_arrow_down"; onTapped: root.shown = false }
            Tool { cx: 960; y: 756 * root.k; icon: "language"; onTapped: root.nextLang() }
            Rectangle {
                x: 540 * root.kx - width / 2; y: 814 * root.k; width: 226 * root.k; height: 8 * root.k
                radius: height / 2; color: "#f4eeee"
                MouseArea {
                    anchors { fill: parent; margins: -18 * root.k }
                    enabled: root.floating
                    cursorShape: enabled ? Qt.SizeAllCursor : Qt.ArrowCursor
                    property point start
                    onPressed: m => start = Qt.point(m.x, m.y)
                    onPositionChanged: m => { root.dx += m.x - start.x; root.dy = Math.min(0, root.dy + m.y - start.y) }
                }
            }
          }
        }
    }

    // ---------- список языков ----------
    PanelWindow {
        visible: root.shown && root.translating && root.picking !== ""
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "#80000000"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        MouseArea { anchors.fill: parent; onClicked: root.picking = "" }

        Rectangle {
            anchors.centerIn: parent
            width: 440; height: parent.height * 0.8
            radius: 36
            color: Theme.glassBase
            MouseArea { anchors.fill: parent }
            Text {
                id: title
                anchors { top: parent.top; topMargin: 24; horizontalCenter: parent.horizontalCenter }
                text: root.picking === "from" ? "Перевести с этого языка:" : "Перевести на этот язык:"
                font.family: Theme.font; font.pixelSize: 20; font.weight: Font.Bold; color: root.cInk
            }
            ListView {
                anchors { fill: parent; topMargin: 70; bottomMargin: 20; leftMargin: 28; rightMargin: 28 }
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                // сначала недавние, потом черта и весь список
                model: root.recent.map(c => ({ code: c, name: root.langName(c) })).concat([{ code: "", name: "" }], root.langs.filter(l => root.recent.indexOf(l.code) < 0))
                delegate: Rectangle {
                    id: lr
                    required property var modelData
                    readonly property bool line: modelData.code === ""
                    readonly property bool sel: modelData.code === (root.picking === "from" ? root.from : root.target)
                    width: ListView.view.width; height: line ? 33 : 64
                    radius: 28
                    color: sel ? Theme.accentContainer : (lrm.containsMouse && !line ? Theme.hover : "transparent")
                    Rectangle { visible: lr.line; anchors.centerIn: parent; width: 120; height: 2; color: Theme.accentSoft }
                    Text { visible: lr.sel; x: 22; anchors.verticalCenter: parent.verticalCenter; text: "check"; font.family: "Material Symbols Rounded"; font.pixelSize: 24; color: root.cInk }
                    Text { x: 62; anchors.verticalCenter: parent.verticalCenter; text: lr.modelData.name; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold; color: root.cInk }
                    MouseArea { id: lrm; anchors.fill: parent; hoverEnabled: true; enabled: !lr.line; onClicked: root.choose(lr.modelData.code) }
                }
            }
        }
    }
}
