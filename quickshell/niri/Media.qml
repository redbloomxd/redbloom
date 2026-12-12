pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Singleton {
    readonly property var player: {
        const ps = Mpris.players.values
        for (let i = 0; i < ps.length; i++) if (ps[i].isPlaying) return ps[i]
        return ps.length > 0 ? ps[0] : null
    }
    readonly property bool active: player !== null
    readonly property bool playing: player ? player.isPlaying : false
    readonly property string title: player ? (player.trackTitle || "") : ""
    readonly property string artUrl: player ? (player.trackArtUrl || "") : ""
    readonly property string artist: player ? (player.trackArtist || "") : ""
    readonly property string album: player ? (player.trackAlbum || "") : ""
    readonly property real length: player && player.length > 0 ? player.length : 0
    readonly property bool canSeek: player !== null && player.canSeek && length > 0
    function position() { return player ? player.position : 0 }
    function seek(sec) { if (canSeek) player.position = Math.max(0, Math.min(length - 0.5, sec)) }
    function toggle() { if (player && player.canTogglePlaying) player.togglePlaying() }
    function next() { if (player && player.canGoNext) player.next() }
    function prev() { if (player && player.canGoPrevious) player.previous() }
}
