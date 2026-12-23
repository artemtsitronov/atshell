pragma Singleton
import Quickshell
import Quickshell.Bluetooth
import QtQuick

Singleton {
    id: blue

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property var connected: Bluetooth.devices.values.filter(d => d.connected)

    readonly property string label: !adapter ? "No adapter" : !on ? "Off"
        : connected.length > 1 ? connected.length + " devices"
        : connected.length === 1 ? connected[0].name : "On"
}
