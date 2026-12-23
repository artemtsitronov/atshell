import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Item {
    id: ctl

    property real reveal: 0
    property bool open: false
    onOpenChanged: {
        Music.wanted = open;
    }

    property var now: new Date()
    property int cpu: 0
    property int ram: 0
    property int bat: 0

    readonly property bool wifiOn: Wifi.on
    property real brightness: 0.5
    property bool brightnessDragging: false

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool volumeMuted: sink?.audio?.muted ?? false
    readonly property bool bluetoothOn: Blue.on
    readonly property int pad: 8
    readonly property int gap: 8
    readonly property real half: (width - 2 * pad - gap) / 2
    readonly property real brightnessY: height - pad - 72
    readonly property real volumeY: brightnessY - gap - 72
    readonly property real togglesY: volumeY - gap - 64
    readonly property real calendarY: pad + 64 + gap

    PwObjectTracker {
        objects: [ctl.sink]
    }

    Process {
        id: brightnessStatus
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const fields = text.trim().split(",");
                if (fields.length >= 4 && !ctl.brightnessDragging)
                    ctl.brightness = parseInt(fields[3]) / 100;
            }
        }
    }

    Timer {
        interval: 3000
        repeat: true
        running: ctl.open
        triggeredOnStart: true
        onTriggered: {
            brightnessStatus.running = true;
        }
    }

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

    CalendarTile {
        id: calendar
        reveal: ctl.reveal
        order: 2
        x: ctl.pad
        y: ctl.calendarY
        width: ctl.width - 2 * ctl.pad
        // short screens keep the controls and drop the calendar
        visible: shown > 0 && ctl.height > 980
        now: ctl.now
    }

    MusicTile {
        id: musicTile
        reveal: ctl.reveal
        order: 3
        x: ctl.pad
        y: ctl.height > 980 ? calendar.y + calendar.height + ctl.gap : ctl.calendarY
        width: ctl.width - 2 * ctl.pad
    }

    // takes whatever height is left
    LyricsTile {
        reveal: ctl.reveal
        order: 4
        x: ctl.pad
        y: musicTile.y + musicTile.height + ctl.gap * Math.min(1, musicTile.height / ctl.gap)
        width: ctl.width - 2 * ctl.pad
        height: Math.max(0, ctl.togglesY - ctl.gap - y)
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

    Tile {
        reveal: ctl.reveal
        order: 10
        x: ctl.pad
        y: ctl.volumeY
        width: ctl.width - 2 * ctl.pad
        height: 72

        Icon {
            x: 16
            anchors.verticalCenter: volumeLabel.verticalCenter
            name: ctl.volumeMuted ? "volume_off" : (ctl.sink?.audio?.volume ?? 0) < 0.5 ? "volume_down" : "volume_up"
        }

        Text {
            id: volumeLabel
            x: 44
            y: wifiLabels.y
            text: ctl.volumeMuted ? "Volume (muted)" : "Volume"
            color: Theme.colors.fg
            font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.baseline: volumeLabel.baseline
            text: ctl.sink && ctl.sink.audio ? Math.round(ctl.sink.audio.volume * 100) + "%" : "--"
            color: Theme.colors.outlineSoft
            font { family: Theme.fontFamily; pixelSize: 12 }
        }

        Slide {
            x: 16
            y: wifiLabels.y + wifiLabels.height - height
            width: parent.width - 32
            value: ctl.sink && ctl.sink.audio ? ctl.sink.audio.volume : 0
            onMoved: position => {
                if (ctl.sink && ctl.sink.audio)
                    ctl.sink.audio.volume = position;
            }
        }


        MouseArea {
            x: 16
            y: 8
            width: 160
            height: 26
            onClicked: {
                if (ctl.sink && ctl.sink.audio)
                    ctl.sink.audio.muted = !ctl.sink.audio.muted;
            }
        }
    }

    Tile {
        reveal: ctl.reveal
        order: 11
        x: ctl.pad
        y: ctl.brightnessY
        width: ctl.width - 2 * ctl.pad
        height: 72

        Icon {
            x: 16
            anchors.verticalCenter: brightnessLabel.verticalCenter
            name: "brightness_medium"
        }

        Text {
            id: brightnessLabel
            x: 44
            y: wifiLabels.y
            text: "Brightness"
            color: Theme.colors.fg
            font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.baseline: brightnessLabel.baseline
            text: Math.round(ctl.brightness * 100) + "%"
            color: Theme.colors.outlineSoft
            font { family: Theme.fontFamily; pixelSize: 12 }
        }

        Slide {
            x: 16
            y: wifiLabels.y + wifiLabels.height - height
            width: parent.width - 32
            value: ctl.brightness
            onMoved: position => {
                ctl.brightnessDragging = true;
                ctl.brightness = position;
                Quickshell.execDetached(["brightnessctl", "set", Math.max(1, Math.round(position * 100)) + "%"]);
            }
            onReleased: ctl.brightnessDragging = false
        }
    }
}
