pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Singleton {
    id: music

    property bool wanted: false     // only look lyrics up while the panel is open

    readonly property var players: Mpris.players.values.filter(p => !p.dbusName.includes("playerctld"))
    readonly property var playing: players.find(p => p.isPlaying) ?? null
    property var last: null
    readonly property var player: playing ?? (players.includes(last) ? last : players[0] ?? null)
    onPlayingChanged: if (playing) last = playing

    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property real length: player?.lengthSupported ? player.length : 0
    readonly property real position: player?.positionSupported ? player.position : 0

    readonly property string track: title === "" ? "" : artist + "\n" + title
    property var lines: []          // { time, text }, time is -1 when not synced
    property var cache: ({})
    property bool searching: false
    readonly property bool synced: lines.length > 0 && lines[0].time >= 0
    readonly property int line: {
        if (!synced) return -1;
        let found = -1;
        for (let index = 0; index < lines.length && lines[index].time <= position + 0.2; index++)
            found = index;
        return found;
    }

    onTrackChanged: { lines = cache[track] ?? []; searching = false; lookup.restart(); }
    onWantedChanged: if (wanted) lookup.restart()

    function clock(seconds) {
        const s = Math.max(0, Math.floor(seconds));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    function parse(entry) {
        if (!entry) return [];
        if (!entry.syncedLyrics)
            return (entry.plainLyrics ?? "").split("\n").filter(l => l.trim() !== "")
                .map(l => ({ time: -1, text: l.trim() }));
        const out = [];
        for (const raw of entry.syncedLyrics.split("\n")) {
            const text = raw.replace(/\[[^\]]*\]/g, "").trim();
            for (const stamp of raw.match(/\[\d+:\d+(\.\d+)?\]/g) ?? []) {
                const parts = stamp.slice(1, -1).split(":");
                out.push({ time: Number(parts[0]) * 60 + Number(parts[1]), text: text || "♪" });
            }
        }
        return out.sort((a, b) => a.time - b.time);
    }

    function fetch() {
        const key = track;
        if (!wanted || key === "" || cache[key]) return;

        const name = title.replace(/\s*[\(\[][^\)\]]*(official|video|audio|lyric|remaster)[^\)\]]*[\)\]]/ig, "");
        const query = artist !== ""
            ? "track_name=" + encodeURIComponent(name) + "&artist_name=" + encodeURIComponent(artist)
            : "q=" + encodeURIComponent(name);
        const seconds = length;
        const request = new XMLHttpRequest();
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE) return;
            if (key === music.track) music.searching = false;
            if (request.status !== 200) return;
            let results = [];
            try { results = JSON.parse(request.responseText); } catch (e) { return; }

            // synced beats plain, then the closest length wins
            const off = r => (r.syncedLyrics ? 0 : 1000) + (seconds > 0 ? Math.abs(r.duration - seconds) : 0);
            const best = results.filter(r => r.syncedLyrics || r.plainLyrics)
                .sort((a, b) => off(a) - off(b))[0];
            cache[key] = parse(best);
            if (key === music.track) music.lines = cache[key];
        };
        request.open("GET", "https://lrclib.net/api/search?" + query);
        request.send();
        searching = true;
    }

    // players often send the title and the artist separately
    Timer { id: lookup; interval: 400; onTriggered: music.fetch() }

    // position does not announce its own changes
    Timer {
        interval: 200
        repeat: true
        running: music.wanted && music.playing !== null
        triggeredOnStart: true
        onTriggered: music.player.positionChanged()
    }
}
