import QtQuick

// A row of icons sharing the workspace blob, laid on its side.
Item {
    id: buttons

    property var icons: []
    readonly property int cell: 30
    signal pressed(int index)

    width: cell * icons.length
    height: cell

    HoverBlob {
        anchors.centerIn: parent
        width: buttons.cell
        height: buttons.width
        rotation: -90
        cell: buttons.cell
        index: mouse.hovered
        color: Theme.colors.primary
        shown: mouse.containsMouse
        tailSpeed: 12
    }

    Row {
        Repeater {
            model: buttons.icons

            Item {
                required property string modelData
                width: buttons.cell
                height: buttons.cell

                Icon {
                    anchors.centerIn: parent
                    name: parent.modelData
                }
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true

        property int hovered: 0

        function follow(px) {
            hovered = Math.max(0, Math.min(buttons.icons.length - 1, Math.floor(px / buttons.cell)));
        }

        onEntered: follow(mouseX)
        onPositionChanged: event => follow(event.x)
        onClicked: event => { follow(event.x); buttons.pressed(hovered); }
    }
}
