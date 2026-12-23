import QtQuick
import Quickshell.Networking

Page {
    id: page

    property var asking: null       // the network we want a password for
    readonly property bool typing: asking !== null

    title: "Wi-Fi"
    status: !Wifi.device ? "No adapter" : !Wifi.on ? "Off" : Wifi.wired ? "Cable connected" : ""
    icons: ["power_settings_new"]
    onPressed: Wifi.toggle()

    // look for networks while this is on screen
    Binding {
        when: Wifi.device !== null && Wifi.on
        target: Wifi.device
        property: "scannerEnabled"
        value: true
    }

    PageList {
        anchors.fill: parent
        values: Wifi.on ? Wifi.networks : []
        empty: !Wifi.device ? "No Wi-Fi adapter" : Wifi.on ? "Looking for networks" : "Wi-Fi is off"

        delegate: ListRow {
            id: row
            required property var modelData
            readonly property bool asked: page.asking === modelData
            property string trouble
            property bool fresh: false      // we are adding it right now

            width: ListView.view.width
            icon: Wifi.icon(modelData)
            title: modelData.name
            active: modelData.connected
            problem: trouble !== ""
            button: modelData.known ? "delete" : ""
            detail: modelData.state === ConnectionState.Connecting ? "Connecting"
                : modelData.state === ConnectionState.Disconnecting ? "Disconnecting"
                : modelData.connected ? "Connected"
                : trouble !== "" ? trouble
                : modelData.known ? "Saved"
                : Wifi.open(modelData) ? "Open"
                : Wifi.simple(modelData) ? "Password needed" : "Needs setup in nmtui"

            onButtonClicked: modelData.forget()
            onClicked: {
                trouble = "";
                if (asked) page.asking = null;
                else if (modelData.connected || modelData.stateChanging) modelData.disconnect();
                else if (modelData.known || Wifi.open(modelData)) modelData.connect();
                else if (Wifi.simple(modelData)) page.asking = modelData;
            }

            Connections {
                target: row.modelData
                function onConnectedChanged() { if (row.modelData.connected) { row.fresh = false; row.trouble = ""; } }
                function onConnectionFailed(reason) {
                    const password = reason === ConnectionFailReason.NoSecrets
                        || reason === ConnectionFailReason.WifiAuthTimeout
                        || reason === ConnectionFailReason.WifiClientDisconnected && row.fresh;
                    row.trouble = password ? "Wrong password?" : "Could not connect";
                    // do not keep a network that never worked
                    if (row.fresh) row.modelData.forget();
                    row.fresh = false;
                    if (password && Wifi.simple(row.modelData)) page.asking = row.modelData;
                }
            }

            Loader {
                width: parent.width
                height: active ? 36 : 0
                active: row.asked
                sourceComponent: Field {
                    hint: "Password"
                    secret: true
                    onCancelled: page.asking = null
                    onAccepted: text => {
                        row.trouble = "";
                        row.fresh = !row.modelData.known;
                        row.modelData.connectWithPsk(text);
                        page.asking = null;
                    }
                }
            }
        }
    }
}
