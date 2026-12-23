pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick

// Notices when the volume, the brightness, the microphone or caps lock change,
// whoever changed them. Shown by OsdPill.
Singleton {
    id: levels

    property bool shown: false
    property string icon: "volume_up"
    property string label: ""       // instead of a bar
    property real value: 0
    property bool caps: false

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property real volume: sink?.audio?.volume ?? -1
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property bool micMuted: source?.audio?.muted ?? false

    function show(icon, value, label) {
        if (quiet.running || Tools.panelOpen) return;
        levels.icon = icon;
        levels.value = value;
        levels.label = label;
        shown = true;
        hide.restart();
    }

    function showVolume() {
        if (volume < 0) return;
        show(muted ? "volume_off" : volume < 0.5 ? "volume_down" : "volume_up", muted ? 0 : volume, "");
    }

    onVolumeChanged: showVolume()
    onMutedChanged: showVolume()
    onMicMutedChanged: show(micMuted ? "mic_off" : "mic", 0, micMuted ? "Microphone off" : "Microphone on")

    // starting up or switching device is not somebody pressing a key
    onSinkChanged: quiet.restart()
    onSourceChanged: quiet.restart()
    Timer { id: quiet; interval: 1000; running: true }
    Timer { id: hide; interval: 1400; onTriggered: levels.shown = false }

    PwObjectTracker { objects: [levels.sink, levels.source] }

    // ---- brightness

    property real most: 0
    Process {
        running: true
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const fields = text.split("\n")[0].split(",");
                if (fields.length < 5) return;
                levels.most = Number(fields[4]);
                backlight.path = "/sys/class/backlight/" + fields[0] + "/brightness";
            }
        }
    }
    FileView {
        id: backlight
        property real last: -1
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const now = Number(text()) / levels.most;
            if (last >= 0) levels.show("brightness_medium", now, "");
            last = now;
        }
    }

    // ---- caps lock, the light on the keyboard knows best

    function readCaps() { light.running = true; }
    Process {
        id: light
        running: true
        command: ["sh", "-c", "sleep 0.05; cat /sys/class/leds/*::capslock/brightness"]
        stdout: StdioCollector {
            onStreamFinished: {
                const on = /[1-9]/.test(text);
                if (on === levels.caps) return;
                levels.caps = on;
                levels.show("keyboard_capslock", 0, on ? "Caps lock on" : "Caps lock off");
            }
        }
    }
}
