import QtQuick
import QtQuick.Layouts

Text {
    id: ic
    property string glyph
    property bool brand: false
    property bool filled: true
    readonly property var names: ({ "\uf001": "music_note", "\uf048": "skip_previous", "\uf04c": "pause", "\uf04b": "play_arrow", "\uf051": "skip_next", "\uf2db": "memory", "\uf390": "developer_board", "\uf538": "memory_alt", "\uf796": "lan", "\uf1eb": "wifi", "\uf293": "bluetooth", "\uf186": "bedtime", "\uf0f3": "notifications", "\uf013": "settings", "\uf011": "power_settings_new", "\uf185": "light_mode", "\uf131": "mic_off", "\uf130": "mic", "\uf6a9": "volume_off", "\uf027": "volume_down", "\uf028": "volume_up", "\uf025": "headphones", "\uf023": "lock", "\uf09c": "lock_open", "\uf1f8": "delete", "\uf328": "content_paste", "\uf00d": "close", "\uf0c5": "content_copy", "\uf002": "search", "\uf2f1": "restart_alt", "\uf2f5": "logout", "\uf007": "person", "\uf2d0": "web_asset", "\uf017": "schedule", "\uf053": "chevron_left", "\uf054": "chevron_right", "\uf009": "dashboard", "\uf625": "monitoring", "\uf53f": "palette", "\uf0c9": "dock_to_bottom", "\uf1de": "tune" })
    readonly property bool known: names[glyph] !== undefined
    text: known ? names[glyph] : glyph
    font.family: known ? "Material Symbols Rounded" : (brand ? "Symbols Nerd Font" : "Font Awesome 7 Free Solid")
    font.variableAxes: known ? ({ "FILL": (filled && !Theme.nothing) ? 1 : 0, "wght": Theme.nothing ? 300 : 500 }) : ({})
    property real size: 14
    font.pixelSize: Math.round((known ? size * 1.25 : size) * Settings.cfg.iconScale)
    renderType: Text.NativeRendering
    font.hintingPreference: Font.PreferNoHinting
    color: Theme.fg
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    Layout.preferredWidth: Math.round(18 * Settings.cfg.iconScale)
    transform: [
        Rotation {
            origin.x: ic.width / 2; origin.y: ic.height / 2
            angle: (ic.visible && Settings.spinActive) ? Settings.spinAngle : 0   // скрытые не подписаны на угол
        },
        // те же кивок, подпрыгивание и резиновая растяжка, что и у печенек: иконка двигается вместе с ними
        Rotation {
            origin.x: ic.width / 2; origin.y: ic.height / 2
            angle: (ic.visible && Settings.cfg.cookieBob) ? Settings.bobAngle : 0
        },
        Translate { y: (ic.visible && Settings.cfg.cookieBob) ? Settings.bobY : 0 },
        Scale {
            origin.x: ic.width / 2; origin.y: ic.height / 2
            xScale: (ic.visible && Settings.cfg.cookieTween) ? 1 + Settings.tweenS : 1
            yScale: (ic.visible && Settings.cfg.cookieTween) ? 1 - Settings.tweenS * 0.8 : 1
        }
    ]
}
