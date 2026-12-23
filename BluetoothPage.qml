import QtQuick
import Quickshell.Bluetooth

Page {
    id: page

    readonly property bool typing: Blue.request?.kind === "enter"
    readonly property var adapter: Blue.adapter

    title: "Bluetooth"
    status: !adapter ? "No adapter" : !Blue.on ? "Off"
        : adapter.discoverable ? "Visible as " + adapter.name
        : adapter.discovering ? "Searching" : ""
    icons: [adapter?.discoverable ? "visibility" : "visibility_off",
            adapter?.discovering ? "close" : "search", "power_settings_new"]
    onPressed: index => {
        if (!adapter) return;
        if (index === 2) adapter.enabled = !adapter.enabled;
        else if (!Blue.on) return;
        else if (index === 1) adapter.discovering = !adapter.discovering;
        else {
            adapter.pairable = !adapter.discoverable;
            adapter.discoverable = !adapter.discoverable;
        }
    }

    // searching makes headphones stutter, so only start by itself without any
    Component.onCompleted: if (Blue.on && Blue.connected.length === 0) adapter.discovering = true
    Component.onDestruction: if (adapter?.discovering) adapter.discovering = false

    ListRow {
        id: request
        readonly property var ask: Blue.request
        width: parent.width
        visible: ask !== null
        height: visible ? implicitHeight : 0
        icon: "bluetooth"
        title: ask?.name ?? ""
        detail: ask?.kind === "confirm" ? "Does it show " + ask.code + "?"
            : ask?.kind === "show" ? "Type " + ask.code + " on it"
            : ask?.kind === "enter" ? "Type the code it shows, or 0000" : "Wants to connect"

        Loader {
            width: parent.width
            height: 36
            active: request.visible
            sourceComponent: request.ask?.kind === "enter" ? enter : choose
        }

        Component {
            id: enter
            Field {
                hint: "Code"
                onAccepted: text => Blue.answer(true, text)
                onCancelled: Blue.answer(false)
            }
        }
        Component {
            id: choose
            Item {
                Buttons {
                    anchors.right: parent.right
                    icons: request.ask?.kind === "show" ? ["close"] : ["close", "check"]
                    onPressed: index => Blue.answer(index === 1)
                }
            }
        }
    }

    PageList {
        anchors.fill: parent
        anchors.topMargin: request.visible ? request.height + 8 : 0
        values: Blue.on ? Blue.devices : []
        empty: !Blue.on ? "Bluetooth is off" : page.adapter.discovering ? "Looking for devices" : "No devices"

        delegate: ListRow {
            required property var modelData
            width: ListView.view.width
            icon: Blue.icon(modelData)
            title: modelData.name
            detail: Blue.detail(modelData)
            active: modelData.connected
            problem: Blue.failed === modelData.address
            button: modelData.paired ? "delete" : ""
            onClicked: Blue.press(modelData)
            onButtonClicked: modelData.forget()
        }
    }
}
