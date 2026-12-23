import QtQuick

Item {
    id: ctl

    property real reveal: 0
    property bool open: false

    property var now: new Date()
    property int cpu: 0
    property int ram: 0
    property int bat: 0

    readonly property bool wifiOn: Wifi.on

    readonly property bool bluetoothOn: Blue.on
    readonly property int pad: 8
    readonly property int gap: 8
    readonly property real half: (width - 2 * pad - gap) / 2
    readonly property real togglesY: height - pad - 64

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

    Tile {
        reveal: ctl.reveal
        order: 8
        x: ctl.pad
        y: ctl.togglesY
        width: ctl.half
        height: 64
        active: ctl.wifiOn

        Icon {
            x: 28 - width / 2
            anchors.verticalCenter: parent.verticalCenter
            name: ctl.wifiOn ? "wifi" : "wifi_off"
            size: wifiClick.containsMouse ? 28 : 24
            Behavior on size { NumberAnimation { duration: 150 } }
            color: ctl.wifiOn ? Theme.colors.primaryText : Theme.colors.fg
        }

        Column {
            id: wifiLabels
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 52
            spacing: 4
            Text {
                text: "Wi-Fi"
                color: ctl.wifiOn ? Theme.colors.primaryText : Theme.colors.fg
                font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
            }
            Text {
                text: Wifi.label
                color: ctl.wifiOn ? Theme.colors.primaryText : Theme.colors.outlineSoft
                font { family: Theme.fontFamily; pixelSize: 14 }
                elide: Text.ElideRight
                width: ctl.half - 68
            }
        }

        MouseArea {
            id: wifiClick
            anchors.fill: parent
            hoverEnabled: true
            onClicked: Wifi.toggle()
        }
    }

    Tile {
        reveal: ctl.reveal
        order: 9
        x: ctl.pad + ctl.half + ctl.gap
        y: ctl.togglesY
        width: ctl.half
        height: 64
        active: ctl.bluetoothOn

        Icon {
            x: 28 - width / 2
            anchors.verticalCenter: parent.verticalCenter
            name: ctl.bluetoothOn ? "bluetooth" : "bluetooth_disabled"
            size: bluetoothClick.containsMouse ? 28 : 24
            Behavior on size { NumberAnimation { duration: 150 } }
            color: ctl.bluetoothOn ? Theme.colors.primaryText : Theme.colors.fg
        }

        Column {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 52
            spacing: 4
            Text {
                text: "Bluetooth"
                color: ctl.bluetoothOn ? Theme.colors.primaryText : Theme.colors.fg
                font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
            }
            Text {
                text: Blue.label
                color: ctl.bluetoothOn ? Theme.colors.primaryText : Theme.colors.outlineSoft
                font { family: Theme.fontFamily; pixelSize: 14 }
                elide: Text.ElideRight
                width: ctl.half - 68
            }
        }

        MouseArea {
            id: bluetoothClick
            anchors.fill: parent
            hoverEnabled: true
            onClicked: if (Blue.adapter) Blue.adapter.enabled = !Blue.on
        }
    }
}
