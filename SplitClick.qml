import QtQuick

// The icon is a switch, the rest of the tile opens its page.
MouseArea {
    id: area

    readonly property bool overSwitch: containsMouse && mouseX < 48
    signal switched
    signal opened

    anchors.fill: parent
    hoverEnabled: true
    onClicked: event => {
        if (event.x < 48) switched();
        else opened();
    }
}
