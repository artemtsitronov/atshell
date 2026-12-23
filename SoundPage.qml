import QtQuick
import Quickshell.Services.Pipewire

Page {
    id: page

    readonly property bool typing: false
    readonly property var devices: Pipewire.nodes.values.filter(n => n.audio && !n.isStream)
        .sort((a, b) => b.isSink - a.isSink || label(a).localeCompare(label(b)))

    function full(node) { return node.description || node.nickname || node.name; }

    // built in devices all start with the name of the sound card
    readonly property string card: {
        const names = Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n.name.startsWith("alsa"))
            .map(n => full(n).split(" "));
        if (names.length < 2) return "";
        let same = 0;
        while (names.every(n => n.length > same + 1 && n[same] === names[0][same])) same++;
        return same > 0 ? names[0].slice(0, same).join(" ") + " " : "";
    }
    function label(node) {
        const name = full(node);
        return card !== "" && name.startsWith(card) ? name.slice(card.length) : name;
    }

    title: "Sound"

    PageList {
        anchors.fill: parent
        values: page.devices
        empty: "No sound devices"

        delegate: ListRow {
            required property var modelData
            width: ListView.view.width
            icon: !modelData.isSink ? "mic" : modelData.name.startsWith("bluez") ? "headphones" : "speaker"
            title: page.label(modelData)
            detail: modelData.isSink ? "Output" : "Input"
            active: modelData === Pipewire.defaultAudioSink || modelData === Pipewire.defaultAudioSource
            onClicked: {
                if (modelData.isSink) Pipewire.preferredDefaultAudioSink = modelData;
                else Pipewire.preferredDefaultAudioSource = modelData;
            }
        }
    }
}
