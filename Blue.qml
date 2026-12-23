pragma Singleton
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import QtQuick

// Bluetooth: pairing, and the questions that come with it.
Singleton {
    id: blue

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property var connected: Bluetooth.devices.values.filter(d => d.connected)
    property var request: null      // { kind, id, device, code } from bluetooth-agent.py
    property var target: null       // what we are pairing or connecting
    property string failed: ""      // address of the last one that did not work

    readonly property string label: !adapter ? "No adapter" : !on ? "Off"
        : connected.length > 1 ? connected.length + " devices"
        : connected.length === 1 ? connected[0].name : "On"

    // the ones we know first, then what is around and has a name
    readonly property var devices: Bluetooth.devices.values
        .filter(d => d.paired || d.connected || !/^([0-9A-F]{2}[-:]){5}[0-9A-F]{2}$/i.test(d.name))
        .sort((a, b) => b.connected - a.connected || b.paired - a.paired || a.name.localeCompare(b.name))

    function icon(device) {
        const kind = device.icon;
        return kind.includes("head") ? "headphones"
            : kind.includes("phone") ? "smartphone"
            : kind.includes("computer") ? "computer"
            : kind.includes("keyboard") ? "keyboard"
            : kind.includes("mouse") || kind.includes("tablet") ? "mouse"
            : kind.includes("gaming") ? "sports_esports"
            : kind.includes("audio") ? "speaker"
            : kind.includes("video") ? "tv"
            : kind.includes("watch") ? "watch" : "bluetooth";
    }

    function detail(device) {
        if (device.pairing) return "Pairing";
        if (device.state === BluetoothDeviceState.Connecting) return "Connecting";
        if (device.state === BluetoothDeviceState.Disconnecting) return "Disconnecting";
        if (device.connected)
            return device.batteryAvailable ? "Connected, " + Math.round(device.battery * 100) + "%" : "Connected";
        if (failed === device.address) return device.paired ? "Could not connect" : "Could not pair";
        return device.paired ? "Paired" : "New";
    }

    function press(device) {
        failed = "";
        if (device.pairing) device.cancelPair();
        else if (device.connected) device.disconnect();
        else {
            target = device;
            patience.restart();
            if (device.paired) device.connect();
            else device.pair();
        }
    }

    function answer(ok, value) {
        if (!request) return;
        if (request.id > 0) agent.write(JSON.stringify({ id: request.id, ok: ok, value: value ?? "" }) + "\n");
        else if (!ok) target?.cancelPair();
        request = null;
    }

    function giveUp() {
        if (target && !target.connected) failed = target.address;
        target = null;
        patience.stop();
    }

    Connections {
        target: blue.target
        ignoreUnknownSignals: true
        function onPairedChanged() {
            if (!blue.target?.paired) return;
            blue.request = null;
            blue.target.trusted = true;     // so it can come back by itself
            blue.target.connect();
        }
        function onPairingChanged() { if (blue.target && !blue.target.pairing) settle.restart(); }
        function onStateChanged() {
            if (blue.target?.connected) { blue.target = null; patience.stop(); }
            else if (blue.target?.state === BluetoothDeviceState.Disconnected) settle.restart();
        }
    }

    // pairing, paired and connecting do not change at the same moment
    Timer {
        id: settle
        interval: 800
        onTriggered: {
            const device = blue.target;
            if (device && !device.pairing && device.state === BluetoothDeviceState.Disconnected) blue.giveUp();
        }
    }
    Timer { id: patience; interval: 45000; onTriggered: blue.giveUp() }

    Process {
        id: agent
        running: blue.adapter !== null
        command: ["python3", Quickshell.shellPath("bluetooth-agent.py")]
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                let message = null;
                try { message = JSON.parse(line); } catch (e) { return; }
                if (message.kind === "done") { blue.request = null; return; }
                message.name = Bluetooth.devices.values.find(d => d.dbusPath === message.device)?.name ?? "A device";
                blue.request = message;
                Tools.showPage("bluetooth");
            }
        }
        onExited: blue.request = null
    }
}
