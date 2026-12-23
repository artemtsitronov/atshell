pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower
import QtQuick

// Everything the action tiles do.
Singleton {
    id: tools

    property bool awake: false
    property bool night: false
    readonly property bool recording: recorder.running && recorder.file !== ""
    readonly property var profile: PowerProfiles.profile
    property bool panelOpen: false  // the sliders are on screen already
    signal closePanel()             // the screen has to be clear for this one
    signal togglePanel()            // on the focused screenr

    signal showPage(string name)    // opens the panel there
    signal search(string text)      // opens the launcher with this in it

      function refresh() { nightStatus.running = true; }

    function sh(command) { Quickshell.execDetached(["sh", "-c", command]); }

    // the panel needs a moment to get out of the way
    function onScreen(command) {
        closePanel();
        sh("sleep 0.7; " + command);
    }

    function toggleNight() {
        night = !night;
        Quickshell.execDetached(["hyprctl", "hyprsunset"].concat(["temperature", night ? "4000" : "6000"]));
    }

    function cycleProfile() {
        PowerProfiles.profile = profile === PowerProfile.PowerSaver ? PowerProfile.Balanced
            : profile === PowerProfile.Balanced && PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance
            : PowerProfile.PowerSaver;
    }

    function screenshot(full) {
        const area = full
            ? '-o "$(hyprctl activeworkspace -j | jq -r .monitor)"'
            : '-g "$area"';
        onScreen((full ? "" : 'area=$(slurp -o) || exit; ')
            + 'dir="$(xdg-user-dir PICTURES)/Screenshots"; mkdir -p "$dir"; '
            + 'file="$dir/Screenshot_$(date +%Y-%m-%d_%H.%M.%S).png"; '
            + 'grim ' + area + ' "$file" && wl-copy < "$file" && '
            + 'notify-send -a Screenshot -i "$file" "Screenshot copied" "$(basename "$file")"');
    }

    function record(full) {
        if (recording) { recorder.signal(2); return; }      // SIGINT lets it finish the file
        if (recorder.running) return;                       // still choosing the area
        closePanel();
        recorder.file = "";
        // mkv stays playable even if the shell restarts halfway
        // slurp waits for its input to end, so it must not get the one of the shell
        recorder.command = ["sh", "-c", "exec </dev/null; sleep 0.7; "
            + (full ? 'set -- -o "$(hyprctl activeworkspace -j | jq -r .monitor)"; '
                    : 'area=$(slurp -o) || exit 0; set -- -g "$area"; ')
            + 'dir="$(xdg-user-dir VIDEOS)/Recordings"; mkdir -p "$dir"; '
            + 'file="$dir/Recording_$(date +%Y-%m-%d_%H.%M.%S).mkv"; echo "file:$file"; '
            + 'exec wf-recorder "$@" -f "$file"'];
        recorder.running = true;
    }

    function pickColor() {
        onScreen('color=$(hyprpicker -a) && [ -n "$color" ] && notify-send -a "Color picker" "$color" "Copied to clipboard"');
    }

    function clipboard() {
        closePanel();
        search(";");
    }

    function shuffleWallpaper() {
        Quickshell.execDetached(["sh", "-c", 'img=$(find "$HOME/Desktop/wallpapers" -type f \\( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.webp" \\) | grep -vxF "$1" | shuf -n1); '
            + '[ -n "$img" ] && PATH="$HOME/.local/bin:$PATH" setwall "$img"', "sh", Theme.colors.wallpaper]);
    }

    function lock() { closePanel(); sh("pidof hyprlock || hyprlock"); }
    function sleep() { closePanel(); sh("pidof hyprlock || { hyprlock & sleep 1; }; systemctl suspend"); }
    function logout() { Hyprland.dispatch(Hyprland.usingLua ? "hl.dsp.exit()" : "exit"); }
    function restart() { Quickshell.execDetached(["systemctl", "reboot"]); }
    function shutdown() { Quickshell.execDetached(["systemctl", "poweroff"]); }

    Process {
        id: nightStatus
        command: ["hyprctl", "hyprsunset", "temperature"]
        stdout: StdioCollector {
            onStreamFinished: {
                const kelvin = parseInt(text);
                if (kelvin > 0) tools.night = kelvin < 6000;
            }
        }
    }

    Process {
        id: recorder
        property string file: ""        // empty until it really records
        stdout: SplitParser {
            onRead: line => { if (line.startsWith("file:")) recorder.file = line.slice(5); }
        }
        onExited: code => {
            if (code === 0 && file !== "") Quickshell.execDetached(["notify-send", "-a", "Recorder", "Recording saved", file.split("/").pop()]);
            file = "";
            if (code !== 0) Quickshell.execDetached(["notify-send", "-a", "Recorder", "Recording failed", "wf-recorder stopped with code " + code]);
        }
    }
}
