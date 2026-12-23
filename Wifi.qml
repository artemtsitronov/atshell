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

    // in steps, so the list does not jump around with every small change
    function bars(network) { return network.signalStrength > 0.6 ? 3 : network.signalStrength > 0.35 ? 2 : 1; }

    readonly property var networks: all.filter(n => n.name !== "")
        .sort((a, b) => b.connected - a.connected || b.known - a.known
            || bars(b) - bars(a) || a.name.localeCompare(b.name))

    function toggle() { Networking.wifiEnabled = !Networking.wifiEnabled; }

    function icon(network) { return ["wifi_1_bar", "wifi_2_bar", "wifi"][bars(network) - 1]; }

    function open(network) {
        return network.security === WifiSecurityType.Open || network.security === WifiSecurityType.Owe;
    }

    // networks that only need a password
    function simple(network) {
        return [WifiSecurityType.Sae, WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk].includes(network.security);
    }
}
