pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Погода через wttr.in (по IP). Обновляется не чаще раза в 10 минут.
Singleton {
    id: root
    property bool ok: false
    property string temp: "--"
    property string desc: ""
    property string city: ""
    property string glyph: "\uf0c2"
    property double last: 0

    function refresh() {
        if (ok && Date.now() - last < 600000) return
        if (!proc.running) proc.running = true
    }

    // коды WorldWeatherOnline -> иконки Font Awesome
    function codeGlyph(c) {
        if (c === 113) return "\uf185"                                   // солнце
        if (c === 116) return "\uf6c4"                                   // переменная облачность
        if (c === 119 || c === 122) return "\uf0c2"                      // облачно
        if ([143, 248, 260].indexOf(c) >= 0) return "\uf75f"             // туман
        if ([200, 386, 389, 392, 395].indexOf(c) >= 0) return "\uf0e7"   // гроза
        if ([179, 227, 230, 323, 326, 329, 332, 335, 338, 368, 371].indexOf(c) >= 0) return "\uf2dc" // снег
        if ([302, 308, 314, 359, 356, 365, 377].indexOf(c) >= 0) return "\uf740" // сильный дождь
        return "\uf73d"                                                  // дождь
    }

    Process {
        id: proc
        command: ["curl", "-s", "--max-time", "8", "https://wttr.in/?format=j1&lang=ru"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text)
                    const c = j.current_condition[0]
                    root.temp = c.temp_C
                    root.desc = (c.lang_ru && c.lang_ru[0]) ? c.lang_ru[0].value : c.weatherDesc[0].value
                    root.city = j.nearest_area && j.nearest_area[0] ? j.nearest_area[0].areaName[0].value : ""
                    root.glyph = root.codeGlyph(parseInt(c.weatherCode))
                    root.ok = true
                    root.last = Date.now()
                } catch (e) {
                    root.ok = false
                }
            }
        }
    }
}
