import QtQuick
import Quickshell
import Quickshell.Widgets

// A pane of the launcher: fixed rows, so typing only swaps what they show.
Rectangle {
    id: pane

    property string label
    property string note
    property var items: []
    property int count: 9
    property int cell: 44
    property bool active: false
    property int index: 0
    property int armed: -1          // row that wants a second Enter
    property real rowsY: 34           // where the rows start
    readonly property var current: items[index] ?? null
    property bool clickSelects: false   // the first click selects, the next one opens
    signal selected(int index)
    signal picked(int index)

    radius: 6
    color: Theme.colors.bg

    Text {
        x: 16
        y: 14
        text: pane.label
        color: Theme.colors.fgMuted
        font { family: Theme.fontFamily; pixelSize: 10 }
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 16
        y: 14
        text: pane.note
        color: Theme.colors.outlineSoft
        font { family: Theme.fontFamily; pixelSize: 10 }
    }

    HoverBlob {
        x: 8
        y: pane.rowsY
        width: 40
        height: pane.cell * pane.count
        cell: pane.cell
        big: 17
        small: 9
        headSpeed: 40
        tailSpeed: 22
        index: pane.index
        color: pane.armed === pane.index ? Theme.colors.error : Theme.colors.primary
        strength: pane.active ? 1 : 0.35
        shown: pane.items.length > 0
    }

    Repeater {
        model: pane.count

        Item {
            id: row
            required property int index
            readonly property var item: pane.items[index] ?? null
            readonly property bool lit: index === pane.index && pane.active

            visible: item !== null
            y: pane.rowsY + index * pane.cell
            width: pane.width
            height: pane.cell

            IconImage {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                visible: (row.item?.image ?? "") !== ""
                implicitSize: 20
                asynchronous: true
                source: visible ? Quickshell.iconPath(row.item.image, "application-x-executable") : ""
            }
            Icon {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                visible: (row.item?.icon ?? "") !== ""
                name: row.item?.icon ?? ""
                color: row.lit ? Theme.colors.primaryText : Theme.colors.fg
            }

            Column {
                x: 56
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x - 16
                Text {
                    width: parent.width
                    text: row.item?.title ?? ""
                    textFormat: Text.PlainText
                    color: row.lit || mouse.containsMouse ? Theme.colors.fg : Theme.colors.fgMuted
                    font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
                    elide: row.item?.kind === "file" ? Text.ElideMiddle : Text.ElideRight
                    maximumLineCount: 1
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    text: pane.armed === row.index ? "Press Enter again" : row.item?.detail ?? ""
                    textFormat: Text.PlainText
                    color: pane.armed === row.index ? Theme.colors.error : Theme.colors.fgMuted
                    opacity: 0.7
                    font { family: Theme.fontFamily; pixelSize: 11 }
                    elide: row.item?.kind === "file" ? Text.ElideLeft : Text.ElideRight
                    maximumLineCount: 1
                }
            }

            // The mouse only selects on a click: on the way to the preview it
            // passes other rows, and those should not take over.
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: event => {
                    if (event.button === Qt.RightButton || pane.clickSelects && !row.lit) pane.selected(row.index);
                    else pane.picked(row.index);
                }
            }
        }
    }
}
