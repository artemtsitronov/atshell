import QtQuick

Tile {
    id: tile

    property var now: new Date()
    property int offset: 0          // months away from this one

    readonly property int cell: 26
    readonly property real column: (width - 32) / 7
    readonly property var month: new Date(now.getFullYear(), now.getMonth() + offset, 1)
    readonly property int firstDay: Qt.locale().firstDayOfWeek % 7
    readonly property int lead: (month.getDay() - firstDay + 7) % 7

    function dayAt(index) {
        return new Date(month.getFullYear(), month.getMonth(), 1 - lead + index);
    }

    height: days.y + days.height + 12

    onRevealChanged: if (reveal === 0) offset = 0

    Text {
        id: title
        x: 16
        y: 12
        text: Qt.formatDate(tile.month, "MMMM yyyy")
        color: Theme.colors.fg
        font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }

        MouseArea {
            anchors.fill: parent
            onClicked: tile.offset = 0
        }
    }

    Buttons {
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: title.verticalCenter
        icons: ["chevron_left", "chevron_right"]
        onPressed: index => tile.offset += index === 0 ? -1 : 1
    }

    Row {
        id: names
        x: 16
        anchors.top: title.bottom
        anchors.topMargin: 8

        Repeater {
            model: 7

            Text {
                required property int index
                width: tile.column
                horizontalAlignment: Text.AlignHCenter
                text: Qt.locale().dayName((tile.firstDay + index) % 7, Locale.ShortFormat).slice(0, 2).toLowerCase()
                color: Theme.colors.fgMuted
                font { family: Theme.fontFamily; pixelSize: 10 }
            }
        }
    }

    Grid {
        id: days
        x: 16
        anchors.top: names.bottom
        anchors.topMargin: 4
        columns: 7

        Repeater {
            model: 42

            Item {
                required property int index
                readonly property var day: tile.dayAt(index)
                readonly property bool today: day.toDateString() === tile.now.toDateString()

                width: tile.column
                height: tile.cell

                Rectangle {
                    anchors.centerIn: parent
                    visible: today
                    width: tile.cell
                    height: width
                    radius: width / 2
                    color: Theme.colors.primary
                }

                Text {
                    anchors.centerIn: parent
                    text: day.getDate()
                    color: today ? Theme.colors.primaryText
                         : day.getMonth() === tile.month.getMonth() ? Theme.colors.fg
                         : Theme.colors.outlineSoft
                    font { family: Theme.fontFamily; pixelSize: 12; weight: today ? Font.Bold : Font.Normal }
                }
            }
        }
    }

    WheelHandler {
        onWheel: event => tile.offset += event.angleDelta.y > 0 ? -1 : 1
    }
}
