import QtQuick

Item {
    id: ctl

    property real reveal: 0
    property bool open: false

    property var now: new Date()
    property int cpu: 0
    property int ram: 0
    property int bat: 0


    readonly property int pad: 8
    readonly property int gap: 8
    readonly property real half: (width - 2 * pad - gap) / 2

    Tile {
        reveal: ctl.reveal
        order: 0
        x: ctl.pad
        y: ctl.pad
        width: ctl.half
        height: 64

        Column {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 16
            Text {
                text: Qt.formatDateTime(ctl.now, "HH:mm")
                color: Theme.colors.fg
                font { family: Theme.fontFamily; pixelSize: 20; weight: Font.DemiBold }
            }
            Text {
                text: Qt.formatDateTime(ctl.now, "ddd d MMMM")
                color: Theme.colors.fgMuted
                font { family: Theme.fontFamily; pixelSize: 12 }
            }
        }
    }

    Tile {
        reveal: ctl.reveal
        order: 1
        x: ctl.pad + ctl.half + ctl.gap
        y: ctl.pad
        width: ctl.half
        height: 64

        Row {
            anchors.centerIn: parent
            Stat { width: (ctl.half - 16) / 3; label: "cpu"; value: ctl.cpu }
            Stat { width: (ctl.half - 16) / 3; label: "ram"; value: ctl.ram }
            Stat { width: (ctl.half - 16) / 3; label: "bat"; value: ctl.bat }
        }
    }
}
