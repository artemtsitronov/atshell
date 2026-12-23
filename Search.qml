pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

// Everything the launcher finds. Apps, windows and commands are matched here,
// files by finder/finder.rs, which keeps its index in memory.
Singleton {
    id: search

    // tuning
    readonly property string web: "https://www.google.com/search?q="
    readonly property string terminal: "foot"
    readonly property int rows: 9

    property string query: ""
    property var results: []        // apps, windows, commands, sums, web
    property var files: []
    property var preview: null      // { kind, size, age, text } of previewed
    property string previewed: ""
    property int asked: 0
    property int indexed: 0

    readonly property string home: Quickshell.env("HOME")

    onQueryChanged: update()

    // called when the launcher opens
    function start() {
        if (query === "") update();
        else query = "";
        finder.send("r");
    }

    function update() {
        results = find(query.trim());
        asked++;
        const special = /^[>;=?]/.test(query);
        if (special) files = [];
        else finder.send("q " + asked + " " + query.trim().replace(/^~\//, ""));
    }

    function look(path) {
        previewed = path;
        preview = null;
        if (path !== "") { asked++; finder.send("p " + asked + " " + path); }
    }

    // ---- matching

    function fit(query, text) {
        if (text === "") return 0;
        const at = text.indexOf(query);
        if (at === 0) return text.length === query.length ? 120 : 100;
        if (at > 0) return /[a-z0-9]/.test(text[at - 1]) ? 55 : 85;
        // first letters: "vsc" finds visual studio code
        const initials = text.split(/[^a-z0-9]+/).map(w => w[0] ?? "").join("");
        if (query.length > 1 && initials.startsWith(query)) return 75;
        if (query.length < 3) return 0;
        let from = -1, first = -1;
        for (const letter of query) {
            from = text.indexOf(letter, from + 1);
            if (from < 0) return 0;
            if (first < 0) first = from;
        }
        return from - first <= query.length * 2 ? 30 : 0;
    }

    function find(text) {
        if (text[0] === ";") return clips(text.slice(1).trim().toLowerCase());
        if (text[0] === ">") return text.length > 1 ? [shell(text.slice(1).trim())] : [];
        if (text[0] === "?") return text.length > 1 ? [online(text.slice(1).trim())] : [];

        const query = text.toLowerCase();
        const found = [];
        for (const app of apps) {
            const score = query === "" ? 1 : Math.max(fit(query, app.low), fit(query, app.more) * 0.5);
            if (score > 0) found.push({ item: app, score: score + habit(app.key) });
        }
        if (query !== "") {
            for (const command of commands) {
                const score = Math.max(fit(query, command.low), fit(query, command.more) * 0.6);
                if (score > 30) found.push({ item: command, score: score - 5 + habit(command.key) });
            }
            for (const w of Hyprland.toplevels.values) {
                const score = Math.max(fit(query, w.title.toLowerCase()), fit(query, (w.wayland?.appId ?? "").toLowerCase()));
                if (score > 30 && w.wayland) found.push({ item: opened(w), score: score + 3 });
            }
        }
        found.sort((a, b) => b.score - a.score || a.item.title.localeCompare(b.item.title));
        const out = found.slice(0, query === "" ? rows : rows - 1).map(f => f.item);
        if (query === "") return out;

        const sum = calculate(text.replace(/^=/, ""));
        if (sum !== null) out.unshift(sum);
        // "shell.qml" looks like a website too, so not when it ends like a file
        const isFile = !/[\/:]/.test(text) && icons[text.split(".").pop().toLowerCase()] !== undefined;
        if (!isFile && /^(https?:\/\/)?([a-z0-9-]+\.)+[a-z]{2,}(\/\S*)?$/i.test(text) || /^(https?:\/\/)?localhost(:\d+)?(\/\S*)?$/i.test(text))
            out.unshift(link(text));
        return out.slice(0, rows - 1).concat([online(text)]);
    }

    // ---- what there is to find

    readonly property var apps: DesktopEntries.applications.values.filter(e => !e.noDisplay).map(e => ({
        kind: "app", key: "app:" + e.id, title: e.name, detail: e.genericName || e.comment || "App",
        image: e.icon, low: e.name.toLowerCase(),
        more: (e.genericName + " " + Array.from(e.keywords ?? []).join(" ")).toLowerCase(),
        text: e.comment,
        run: () => start_(e),
        actions: Array.from(e.actions ?? []).map(a => ({ title: a.name, icon: "play_circle", run: () => a.execute() }))
    }))

    function start_(entry) {
        if (entry.runInTerminal)
            Quickshell.execDetached({ command: [terminal, "-e", ...entry.command], workingDirectory: entry.workingDirectory || home });
        else entry.execute();
    }

    function command(title, icon, more, run, confirm) {
        return { kind: "command", key: "command:" + title, title: title, detail: "Command", icon: icon,
                 low: title.toLowerCase(), more: more, run: run, confirm: confirm ?? false, actions: [] };
    }

    readonly property var commands: [
        command("Lock", "lock", "screen", () => Tools.lock()),
        command("Sleep", "bedtime", "suspend", () => Tools.sleep()),
        command("Log out", "logout", "exit quit", () => Tools.logout(), true),
        command("Restart", "restart_alt", "reboot", () => Tools.restart(), true),
        command("Shut down", "power_settings_new", "power off", () => Tools.shutdown(), true),
        command("Wi-Fi", "wifi", "wifi network internet", () => Tools.showPage("wifi")),
        command("Bluetooth", "bluetooth", "devices headphones", () => Tools.showPage("bluetooth")),
        command("Sound", "volume_up", "audio output microphone volume", () => Tools.showPage("sound")),
        command("Control center", "apps", "settings panel calendar", () => Tools.togglePanel()),
        command("Screenshot area", "screenshot_region", "capture", () => Tools.screenshot(false)),
        command("Screenshot screen", "screenshot_region", "capture full", () => Tools.screenshot(true)),
        command("Record area", "videocam", "screen video stop", () => Tools.record(false)),
        command("Record screen", "videocam", "video stop full", () => Tools.record(true)),
        command("Color picker", "colorize", "colour hex", () => Tools.pickColor()),
        command("Night light", "nightlight", "warm blue", () => Tools.toggleNight()),
        command("Keep awake", "coffee", "caffeine idle", () => Tools.awake = !Tools.awake),
        command("Do not disturb", "notifications_off", "silent mute notifications", () => Notifs.muted = !Notifs.muted),
        command("Power mode", "bolt", "performance balanced saver battery", () => Tools.cycleProfile()),
        command("Shuffle wallpaper", "wallpaper", "background random", () => Tools.shuffleWallpaper())
    ]

    function opened(w) {
        return { kind: "window", key: "", title: w.title, detail: "Open on workspace " + (w.workspace?.name ?? "?"),
                 image: DesktopEntries.heuristicLookup(w.wayland.appId)?.icon ?? w.wayland.appId,
                 run: () => w.wayland.activate(),
                 actions: [{ title: "Close window", icon: "close", run: () => w.wayland.close() }] };
    }

    function online(text) {
        return { kind: "web", key: "", title: text, detail: "Search the web", icon: "search",
                 run: () => browse(web + encodeURIComponent(text)), actions: [] };
    }

    function link(text) {
        const url = /^https?:/i.test(text) ? text : (/^localhost/i.test(text) ? "http://" : "https://") + text;
        return { kind: "web", key: "", title: text, detail: "Open website", icon: "language",
                 run: () => browse(url), actions: [copying("Copy link", url)] };
    }

    function shell(text) {
        return { kind: "command", key: "", title: text, detail: "Run", icon: "terminal",
                 run: () => Quickshell.execDetached({ command: ["sh", "-c", text], workingDirectory: home }),
                 actions: [{ title: "Run in terminal", icon: "terminal",
                             run: () => Quickshell.execDetached({ command: [terminal, "--hold", "sh", "-c", text], workingDirectory: home }) }] };
    }

    function file(entry) {
        const path = entry.path.startsWith("/") ? entry.path : home + "/" + entry.path;
        const name = path.split("/").pop();
        const folder = path.slice(0, -name.length - 1);
        return { kind: "file", key: "", path: path, title: name, icon: fileIcon(name, entry.dir),
                 detail: folder === home ? "~" : folder.replace(home + "/", "~/"),
                 run: () => openFile(path),
                 actions: [
                     { title: entry.dir ? "Open folder" : "Open file", icon: "open_in_new", run: () => openFile(path) },
                     { title: entry.dir ? "Show in folder" : "Open folder", icon: "folder_open", run: () => reveal(path, folder) },
                     { title: "Terminal here", icon: "terminal",
                       run: () => Quickshell.execDetached({ command: [terminal], workingDirectory: entry.dir ? path : folder }) },
                     copying("Copy path", path)
                 ] };
    }

    // the folder, with this one selected in it
    function reveal(path, folder) {
        Quickshell.execDetached(["sh", "-c", 'command -v dolphin >/dev/null && exec dolphin --select "$1"; exec xdg-open "$2"', "sh", path, folder]);
    }
    function browse(where) { Quickshell.execDetached(["xdg-open", where]); }

    // your default app for it. xdg-open can not start the ones that need a terminal
    function openFile(path) {
        Quickshell.execDetached(["sh", "-c", `
            app=$(xdg-mime query default "$(xdg-mime query filetype "$1")")
            for dir in "$HOME/.local/share" /usr/local/share /usr/share; do
                entry="$dir/applications/$app"
                [ -n "$app" ] && [ -f "$entry" ] || continue
                grep -q "^Terminal=true" "$entry" || break
                run=$(sed -n "s/^Exec=//p" "$entry" | head -n1 | sed "s/ %[a-zA-Z]//g")
                exec "$2" -e sh -c "$run \\"\\$1\\"" sh "$1"
            done
            exec xdg-open "$1"`, "sh", path, terminal]);
    }
    function copying(title, text) {
        return { title: title, icon: "content_copy", run: () => Quickshell.clipboardText = text };
    }

    readonly property var kinds: ({
        image: "png jpg jpeg webp gif svg bmp avif heic ico", movie: "mp4 mkv webm mov avi",
        music_note: "mp3 flac ogg opus wav m4a", picture_as_pdf: "pdf",
        folder_zip: "zip tar gz xz zst 7z rar bz2",
        code: "qml js ts jsx tsx py rs go c h cpp hpp java kt lua sh bash fish html css scss json toml yaml yml xml frag vert nix sql"
    })
    readonly property var icons: {
        const out = {};
        for (const icon in kinds) for (const end of kinds[icon].split(" ")) out[end] = icon;
        return out;
    }
    function fileIcon(name, dir) {
        return dir ? "folder" : icons[name.split(".").pop().toLowerCase()] ?? "description";
    }

    // ---- sums: + - * / % ^ ( ) and a few functions, nothing else gets in

    function calculate(text) {
        if (!/\d/.test(text) || !/[-+*\/%^(]/.test(text.trim().slice(1))) return null;
        const tokens = text.toLowerCase().replace(/,/g, ".").match(/\d+\.?\d*(?:e[+-]?\d+)?|\.\d+|[a-z]+|[-+*\/%^()]|\S/g) ?? [];
        const functions = { sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan, log: Math.log10,
                            ln: Math.log, abs: Math.abs, round: Math.round, floor: Math.floor, ceil: Math.ceil };
        let at = 0;
        const bad = () => { throw new Error("not a sum"); };
        const need = t => tokens[at] === t ? at++ : bad();
        function value() {
            const t = tokens[at++];
            if (t === undefined) bad();
            if (t === "(") { const v = sum(); need(")"); return v; }
            if (t === "-") return -power();
            if (t === "+") return power();
            if (t === "pi") return Math.PI;
            if (t === "e") return Math.E;
            if (functions[t]) { need("("); const v = sum(); need(")"); return functions[t](v); }
            return /^[\d.]/.test(t) ? Number(t) : bad();
        }
        function power() { const v = value(); return tokens[at] === "^" ? (at++, Math.pow(v, power())) : v; }
        function product() {
            let v = power();
            while (["*", "/", "%"].includes(tokens[at])) {
                const t = tokens[at++], w = power();
                v = t === "*" ? v * w : t === "/" ? v / w : v % w;
            }
            return v;
        }
        function sum() {
            let v = product();
            while (["+", "-"].includes(tokens[at])) v = tokens[at++] === "+" ? v + product() : v - product();
            return v;
        }
        let result = 0;
        try { result = sum(); if (at < tokens.length) return null; } catch (e) { return null; }
        if (!isFinite(result)) return null;
        const answer = String(Number(result.toPrecision(12)));
        const copy = copying("Copy", answer);
        return { kind: "sum", key: "", title: answer, detail: text.trim() + ", Enter copies", icon: "calculate", run: copy.run, actions: [] };
    }

    // ---- clipboard, only after ";" so nothing private shows up by accident

    property var history: []
    function clips(query) {
        if (!clipList.running && history.length === 0) clipList.running = true;
        return history.filter(c => c.low.includes(query)).slice(0, rows);
    }
    function forgetClips() { history = []; }

    Process {
        id: clipList
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                search.history = text.split("\n").slice(0, 500).filter(l => l.includes("\t")).map(line => {
                    const shown = line.slice(line.indexOf("\t") + 1);
                    return { kind: "clip", key: "", title: shown.trim(), detail: "Clipboard, Enter copies", icon: "content_paste",
                             text: shown, low: shown.toLowerCase(), actions: [],
                             run: () => Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist decode | wl-copy', "sh", line]) };
                });
                if (search.query[0] === ";") search.results = search.find(search.query.trim());
            }
        }
    }

    // ---- what you use often comes first

    property var habits: ({})
    function habit(key) {
        const h = habits[key];
        if (!h) return 0;
        const days = (Date.now() - h.last) / 86400000;
        return Math.min(30, h.count * 4) / (1 + days / 7);
    }
    function remember(key) {
        if (!key) return;
        habits[key] = { count: (habits[key]?.count ?? 0) + 1, last: Date.now() };
        store.setText(JSON.stringify(habits));
    }
    FileView {
        id: store
        path: Quickshell.statePath("launcher.json")
        blockLoading: true
        printErrors: false
        onLoaded: { try { search.habits = JSON.parse(text()); } catch (e) {} }
    }

    // ---- files

    Process {
        id: finder
        running: true
        // built once, and again whenever the source is newer
        command: ["sh", "-c", 'mkdir -p "${2%/*}"; [ "$2" -nt "$1" ] || rustc -O -o "$2.new" "$1" && [ ! -e "$2.new" ] || mv "$2.new" "$2"; exec "$2"',
                  "sh", Quickshell.shellPath("finder/finder.rs"), Quickshell.cachePath("finder")]
        stdinEnabled: true
        function send(line) { if (running) write(line + "\n"); }
        stdout: SplitParser {
            onRead: line => {
                let message = null;
                try { message = JSON.parse(line); } catch (e) { return; }
                if (message.indexed !== undefined) search.indexed = message.indexed;
                else if (message.preview !== undefined) search.preview = message;
                else if (!/^[>;=?]/.test(search.query)) search.files = message.files.map(f => search.file(f));
            }
        }
    }
}
