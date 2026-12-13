pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    readonly property bool dyn: Settings.cfg.dynamicColors
    property alias c: palette

    FileView {
        path: Quickshell.shellPath("colors.json")
        watchChanges: true
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: palette
            property string primary: "#c4b5fd"
            property string on_primary: "#2a1f55"
            property string primary_container: "#413575"
            property string on_primary_container: "#e6deff"
            property string secondary: "#cbc2dc"
            property string secondary_container: "#3d3750"
            property string on_secondary_container: "#e8def8"
            property string tertiary_container: "#633b48"
            property string on_tertiary_container: "#ffd8e4"
            property string tertiary: "#efb8c8"
            property string error: "#ff6b6b"
            property string surface: "#13111a"
            property string on_surface: "#e6e1ec"
            property string on_surface_variant: "#9a96a6"
            property string outline: "#7a7686"
            property string outline_variant: "#4a4656"
            property string surface_container: "#1e1b26"
            property string surface_container_low: "#191720"
            property string surface_container_high: "#2a2733"
            property string surface_container_highest: "#35323e"
        }
    }

    // ---------- палитры Nothing ----------
    readonly property var np: {
        const t = Settings.cfg.nothingTone
        if (t === "white") return {
            accent: "#111113", inkAccent: "#ffffff", accentSoft: "#e3e3e7", inkAccentSoft: "#0a0a0b",
            accentContainer: "#e9e9ed", inkAccentContainer: "#0a0a0b", tertiaryContainer: "#efeff2", inkTertiaryContainer: "#0a0a0b",
            solid: "#f6f6f8", glassBase: "#f6f6f8", glassCap: "#ececf0", card: "#ffffff", track: "#dcdce1",
            fg: "#0a0a0b", dim: "#6c6c72", faint: "#9a9aa0", hairline: "#d3d3d9", dotOff: "#d3d3d9", tile: "#ffffff", popBorder: "#c6c6cc" }
        if (t === "graphite") return {
            accent: "#f2f2f2", inkAccent: "#000000", accentSoft: "#3a3a3e", inkAccentSoft: "#ffffff",
            accentContainer: "#34343a", inkAccentContainer: "#ffffff", tertiaryContainer: "#2c2c30", inkTertiaryContainer: "#ffffff",
            solid: "#111113", glassBase: "#111113", glassCap: "#1a1a1d", card: "#1c1c1f", track: "#38383d",
            fg: "#ffffff", dim: "#9a9aa0", faint: "#6e6e74", hairline: "#38383d", dotOff: "#38383d", tile: "#111113", popBorder: "#4a4a50" }
        return {
            accent: "#f2f2f2", inkAccent: "#000000", accentSoft: "#2a2a2c", inkAccentSoft: "#ffffff",
            accentContainer: "#242426", inkAccentContainer: "#ffffff", tertiaryContainer: "#1b1b1d", inkTertiaryContainer: "#ffffff",
            solid: "#000000", glassBase: "#000000", glassCap: "#0f0f10", card: "#161618", track: "#2c2c2e",
            fg: "#ffffff", dim: "#98989d", faint: "#636366", hairline: "#2c2c2e", dotOff: "#2c2c2e", tile: "#000000", popBorder: "#3a3a3c" }
    }
    readonly property color nAccent: Settings.cfg.nothingAccent
    readonly property color tile: np.tile
    readonly property color popBorder: np.popBorder

    readonly property color accent: nothing ? np.accent : dyn ? palette.primary : Settings.cfg.accent
    readonly property color inkAccent: nothing ? np.inkAccent : dyn ? palette.on_primary : "#14161c"
    readonly property color accentSoft: nothing ? np.accentSoft : dyn ? palette.secondary_container : Qt.tint("#1e1b26", Qt.alpha(accent, 0.28))
    readonly property color inkAccentSoft: nothing ? np.inkAccentSoft : dyn ? palette.on_secondary_container : fg
    readonly property color accentContainer: nothing ? np.accentContainer : dyn ? palette.primary_container : accentSoft
    readonly property color inkAccentContainer: nothing ? np.inkAccentContainer : dyn ? palette.on_primary_container : fg
    readonly property color tertiary: nothing ? nAccent : dyn ? palette.tertiary : accent
    readonly property color tertiaryContainer: nothing ? np.tertiaryContainer : dyn ? palette.tertiary_container : accentSoft
    readonly property color inkTertiaryContainer: nothing ? np.inkTertiaryContainer : dyn ? palette.on_tertiary_container : fg
    readonly property color solid: nothing ? np.solid : dyn ? palette.surface : "#13111a"
    readonly property color glassBase: nothing ? np.glassBase : dyn ? palette.surface_container : "#1e1b26"
    readonly property color frame: Qt.alpha(glassBase, Settings.cfg.barOpacity)
    readonly property color panelBg: frame
    readonly property color glassCap: nothing ? np.glassCap : track
    readonly property color glassBorder: nothing ? hairline : "transparent"
    readonly property color card: nothing ? np.card : dyn ? Qt.alpha(palette.surface_container_high, 0.92) : "#2a2733"
    readonly property color track: nothing ? np.track : dyn ? palette.surface_container_highest : "#35323e"
    readonly property color fg: nothing ? np.fg : dyn ? palette.on_surface : "#e6e1ec"
    readonly property color dim: nothing ? np.dim : dyn ? palette.on_surface_variant : "#9a96a6"
    readonly property color faint: nothing ? np.faint : dyn ? palette.outline : "#6a6676"
    readonly property color danger: nothing ? nAccent : dyn ? palette.error : "#ff6b6b"
    readonly property color border: nothing ? hairline : Qt.alpha(dyn ? palette.outline_variant : "#4a4656", 0.6)
    readonly property color hairline: np.hairline
    readonly property color dotOff: Settings.cfg.dotOffVisible ? np.dotOff : "transparent"
    readonly property color hover: Qt.alpha(fg, 0.08)
    readonly property string font: Settings.cfg.uiFont !== "" ? Settings.cfg.uiFont : (nothing ? "JetBrains Mono" : "Inter")
    readonly property bool nothing: Settings.cfg.uiTheme === "nothing"
    onNothingChanged: Wall.theme(nothing ? "nothing" : "material")
    // акцент или тон Nothing поменялись: перекрасить и приложения
    readonly property string nKey: Settings.cfg.nothingAccent + "|" + Settings.cfg.nothingTone
    onNKeyChanged: if (nothing) recolorApps.restart()
    Timer { id: recolorApps; interval: 500; onTriggered: Wall.recolor(Settings.cfg.variant) }
    readonly property string headFont: Settings.cfg.uiFont !== "" ? Settings.cfg.uiFont : (nothing ? "JetBrains Mono" : "Inter Display")
    readonly property var headAxes: ({})
    readonly property int radius: Settings.cfg.barRadius
    // Nothing: механика вместо желе. Короткие ходы, без отскока, чёткие рамки
    readonly property int cardR: Settings.cfg.cardRadius >= 0 ? Settings.cfg.cardRadius : (nothing ? 24 : 32)
    readonly property real popFrom: nothing ? 0.96 : 0.86
    readonly property int popMs: Math.round((nothing ? 240 : 420) / Math.max(0.25, Settings.cfg.animSpeed))
    readonly property int borderW: Settings.cfg.borders === "on" ? 1 : (Settings.cfg.borders === "off" ? 0 : (nothing ? 1 : 0))
    readonly property bool matrix: nothing && Settings.cfg.dotMatrix
    readonly property real dotStep: Settings.cfg.dotSpacing
    readonly property real dotRound: Settings.cfg.dotShape === "square" ? 0.12 : 1
    readonly property string hh: Settings.cfg.clock24 ? "HH" : "hh"
    readonly property string hhmm: hh + ":mm"
    // пружинистая кривая M3 Expressive
    readonly property var spring: nothing ? [0.16, 1.0, 0.3, 1.0, 1, 1] : [0.38, 1.21, 0.22, 1.0, 1, 1]
    readonly property string style: Settings.cfg.barStyle
    readonly property bool framed: style === "frame"
    // сторона бара: в стилях «top» и «left» фиксирована, в «рамке» выбирается в настройках
    readonly property string side: style === "top" ? "top" : (style === "left" ? "left" : Settings.cfg.frameSide)
    readonly property bool vertical: side === "left" || side === "right"
    readonly property int frameW: framed ? Settings.cfg.frameThickness : 0
    readonly property int barThick: style === "left" ? Settings.cfg.barSize + 6 : Settings.cfg.barSize
    // толщина бара у каждого края (0, если бар не с этой стороны)
    readonly property int barL: side === "left" ? barThick : 0
    readonly property int barR: side === "right" ? barThick : 0
    readonly property int barT: side === "top" ? barThick : 0
    readonly property int barB: side === "bottom" ? barThick : 0
    // сколько занято у каждого края: бар или тонкая рамка
    readonly property int insL: side === "left" ? barThick : frameW
    readonly property int insR: side === "right" ? barThick : frameW
    readonly property int insT: side === "top" ? barThick : frameW
    readonly property int insB: side === "bottom" ? barThick : frameW
    // старые имена
    readonly property int barW: barL
    readonly property int topH: barT
}
