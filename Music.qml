pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Singleton {
    id: music

    property bool wanted: false     // only follow the position while the panel is open

    readonly property var players: Mpris.players.values.filter(p => !p.dbusName.includes("playerctld"))
    readonly property var playing: players.find(p => p.isPlaying) ?? null
    property var last: null
    readonly property var player: playing ?? (players.includes(last) ? last : players[0] ?? null)
    onPlayingChanged: if (playing) last = playing

    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property real length: player?.lengthSupported ? player.length : 0
    readonly property real position: player?.positionSupported ? player.position : 0

    function clock(seconds) {
        const s = Math.max(0, Math.floor(seconds));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // position does not announce its own changes
    Timer {
        interval: 200
        repeat: true
        running: music.wanted && music.playing !== null
        triggeredOnStart: true
        onTriggered: music.player.positionChanged()
    }
}
