import QtQuick

// A square tile: icon with a small label, like the stats.
Tile {
    id: tile

    property string icon
    property string label
    property bool confirm: false    // ask for a second click
    property bool armed: false
    property color ink: armed ? Theme.colors.errorText
                      : active ? Theme.colors.primaryText : Theme.colors.fg
    signal triggered(int button)

    height: 64
    color: armed ? Theme.colors.error
         : active ? Theme.colors.primary : Qt.lighter(Theme.colors.bg, 1.6)

    onRevealChanged: if (reveal === 0) armed = false

    Timer {
        running: tile.armed
        interval: 3000
        onTriggered: tile.armed = false
    }

    Item {
        id: spot
        anchors.horizontalCenter: parent.horizontalCenter
        y: 12
        width: 24
        height: 24

        Icon {
            anchors.centerIn: parent
            name: tile.icon
            color: tile.ink
            size: mouse.containsMouse ? 28 : 22
            Behavior on size { NumberAnimation { duration: 150 } }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 40
        text: tile.armed ? "sure?" : tile.label
        color: tile.armed || tile.active ? tile.ink : Theme.colors.fgMuted
        font { family: Theme.fontFamily; pixelSize: 10 }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (tile.confirm && !tile.armed) { tile.armed = true; return; }
            tile.armed = false;
            tile.triggered(event.button);
        }
    }
}
