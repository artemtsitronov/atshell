pragma Singleton
import Quickshell
import Quickshell.Networking
import QtQuick

Singleton {
    id: wifi

    readonly property bool on: Networking.wifiEnabled
    readonly property var devices: Networking.devices.values
    readonly property var device: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var all: device?.networks.values ?? []
    readonly property var current: all.find(n => n.connected) ?? null

    readonly property string label: !on ? "Off" : current ? current.name
        : all.some(n => n.state === ConnectionState.Connecting) ? "Connecting" : "On"

    function toggle() { Networking.wifiEnabled = !Networking.wifiEnabled; }
}
