import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Item {
    id: ctl

    property real reveal: 0
    property bool open: false
    onOpenChanged: {
        Music.wanted = open;
        if (open) Tools.refresh();
    }

    property var now: new Date()
    property int cpu: 0
    property int ram: 0
    property int bat: 0

    // wifi, bluetooth or sound, in place of the calendar and the music
    property string page: ""
    property string lastPage: ""
    onPageChanged: if (page !== "") lastPage = page
    onRevealChanged: if (reveal === 0) page = ""
    readonly property bool typing: open && (pages.item?.typing ?? false)
    property real turned: page !== "" ? 1 : 0
    Behavior on turned { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    readonly property bool wifiOn: Wifi.on
    property real brightness: 0.5
    property bool brightnessDragging: false

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool volumeMuted: sink?.audio?.muted ?? false
    readonly property bool micMuted: source?.audio?.muted ?? false
    readonly property bool bluetoothOn: Blue.on
    readonly property int pad: 8
    readonly property int gap: 8
    readonly property real half: (width - 2 * pad - gap) / 2
    readonly property real brightnessY: height - pad - 72
    readonly property real volumeY: brightnessY - gap - 72
    readonly property real togglesY: volumeY - gap - 64
    readonly property real sessionY: togglesY - gap - 64
    readonly property real commandsY: sessionY - gap - 64
    readonly property real switchesY: commandsY - gap - 64
    readonly property real fifth: (width - 2 * pad - 4 * gap) / 5
    readonly property real calendarY: pad + 64 + gap

    function slot(index) { return pad + index * (fifth + gap); }

    PwObjectTracker {
        objects: [ctl.sink, ctl.source]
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
        visible: opacity > 0 && ctl.height > 980
        opacity: shown * (1 - ctl.turned)
        now: ctl.now
    }

    MusicTile {
        id: musicTile
        reveal: ctl.reveal
        order: 3
        x: ctl.pad
        visible: opacity > 0
        opacity: shown * (1 - ctl.turned)
        y: ctl.height > 980 ? calendar.y + calendar.height + ctl.gap : ctl.calendarY
        width: ctl.width - 2 * ctl.pad
    }

    // takes whatever height is left
    LyricsTile {
        reveal: ctl.reveal
        order: 4
        x: ctl.pad
        visible: opacity > 0
        opacity: shown * (1 - ctl.turned)
        y: musicTile.y + musicTile.height + ctl.gap * Math.min(1, musicTile.height / ctl.gap)
        width: ctl.width - 2 * ctl.pad
        height: Math.max(0, ctl.switchesY - ctl.gap - y)
    }

    Tile {
        reveal: ctl.reveal
        order: 2
        x: ctl.pad
        y: ctl.calendarY
        width: ctl.width - 2 * ctl.pad
        height: ctl.switchesY - ctl.gap - y
        visible: opacity > 0
        opacity: shown * ctl.turned

        Loader {
            id: pages
            anchors.fill: parent
            active: ctl.turned > 0
            source: ctl.lastPage === "wifi" ? "WifiPage.qml"
                  : ctl.lastPage === "bluetooth" ? "BluetoothPage.qml"
                  : ctl.lastPage === "sound" ? "SoundPage.qml" : ""

            Connections {
                target: pages.item
                ignoreUnknownSignals: true
                function onBack() { ctl.page = ""; }
            }
        }
    }

    // switches
    ActionTile {
        reveal: ctl.reveal
        order: 5
        x: ctl.slot(0)
        y: ctl.switchesY
        width: ctl.fifth
        icon: Notifs.muted ? "notifications_off" : "notifications"
        label: "silent"
        active: Notifs.muted
        onTriggered: Notifs.muted = !Notifs.muted
    }

    ActionTile {
        reveal: ctl.reveal
        order: 5
        x: ctl.slot(1)
        y: ctl.switchesY
        width: ctl.fifth
        icon: ctl.micMuted ? "mic_off" : "mic"
        label: ctl.micMuted ? "muted" : "mic"
        active: ctl.micMuted
        onTriggered: if (ctl.source?.audio) ctl.source.audio.muted = !ctl.micMuted
    }

    ActionTile {
        reveal: ctl.reveal
        order: 5
        x: ctl.slot(2)
        y: ctl.switchesY
        width: ctl.fifth
        icon: "nightlight"
        label: "night"
        active: Tools.night
        onTriggered: Tools.toggleNight()
    }

    ActionTile {
        reveal: ctl.reveal
        order: 5
        x: ctl.slot(3)
        y: ctl.switchesY
        width: ctl.fifth
        icon: "coffee"
        label: "awake"
        active: Tools.awake
        onTriggered: Tools.awake = !Tools.awake
    }

    ActionTile {
        reveal: ctl.reveal
        order: 5
        x: ctl.slot(4)
        y: ctl.switchesY
        width: ctl.fifth
        icon: Tools.profile === PowerProfile.PowerSaver ? "energy_savings_leaf"
            : Tools.profile === PowerProfile.Performance ? "bolt" : "balance"
        label: Tools.profile === PowerProfile.PowerSaver ? "saver"
            : Tools.profile === PowerProfile.Performance ? "fast" : "balanced"
        active: Tools.profile !== PowerProfile.Balanced
        onTriggered: Tools.cycleProfile()
    }

    // commands, right click takes the whole screen
    ActionTile {
        reveal: ctl.reveal
        order: 6
        x: ctl.slot(0)
        y: ctl.commandsY
        width: ctl.fifth
        icon: "screenshot_region"
        label: "shot"
        onTriggered: button => Tools.screenshot(button === Qt.RightButton)
    }

    ActionTile {
        reveal: ctl.reveal
        order: 6
        x: ctl.slot(1)
        y: ctl.commandsY
        width: ctl.fifth
        icon: Tools.recording ? "stop_circle" : "videocam"
        label: Tools.recording ? "stop" : "record"
        active: Tools.recording
        onTriggered: button => Tools.record(button === Qt.RightButton)
    }

    ActionTile {
        reveal: ctl.reveal
        order: 6
        x: ctl.slot(2)
        y: ctl.commandsY
        width: ctl.fifth
        icon: "colorize"
        label: "color"
        onTriggered: Tools.pickColor()
    }

    ActionTile {
        reveal: ctl.reveal
        order: 6
        x: ctl.slot(3)
        y: ctl.commandsY
        width: ctl.fifth
        icon: "content_paste"
        label: "clips"
        onTriggered: Tools.clipboard()
    }

    ActionTile {
        reveal: ctl.reveal
        order: 6
        x: ctl.slot(4)
        y: ctl.commandsY
        width: ctl.fifth
        icon: "wallpaper"
        label: "shuffle"
        onTriggered: Tools.shuffleWallpaper()
    }

    // session
    ActionTile {
        reveal: ctl.reveal
        order: 7
        x: ctl.slot(0)
        y: ctl.sessionY
        width: ctl.fifth
        icon: "lock"
        label: "lock"
        onTriggered: Tools.lock()
    }

    ActionTile {
        reveal: ctl.reveal
        order: 7
        x: ctl.slot(1)
        y: ctl.sessionY
        width: ctl.fifth
        icon: "bedtime"
        label: "sleep"
        onTriggered: Tools.sleep()
    }

    ActionTile {
        reveal: ctl.reveal
        order: 7
        x: ctl.slot(2)
        y: ctl.sessionY
        width: ctl.fifth
        icon: "logout"
        label: "log out"
        confirm: true
        onTriggered: Tools.logout()
    }

    ActionTile {
        reveal: ctl.reveal
        order: 7
        x: ctl.slot(3)
        y: ctl.sessionY
        width: ctl.fifth
        icon: "restart_alt"
        label: "restart"
        confirm: true
        onTriggered: Tools.restart()
    }

    ActionTile {
        reveal: ctl.reveal
        order: 7
        x: ctl.slot(4)
        y: ctl.sessionY
        width: ctl.fifth
        icon: "power_settings_new"
        label: "off"
        confirm: true
        onTriggered: Tools.shutdown()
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
            size: wifiClick.overSwitch ? 28 : 24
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

        SplitClick {
            id: wifiClick
            onSwitched: Wifi.toggle()
            onOpened: ctl.page = ctl.page === "wifi" ? "" : "wifi"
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
            size: bluetoothClick.overSwitch ? 28 : 24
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

        SplitClick {
            id: bluetoothClick
            onSwitched: if (Blue.adapter) Blue.adapter.enabled = !Blue.on
            onOpened: ctl.page = ctl.page === "bluetooth" ? "" : "bluetooth"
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
            anchors.rightMargin: 40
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


        Buttons {
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: volumeLabel.verticalCenter
            icons: ["chevron_right"]
            onPressed: ctl.page = ctl.page === "sound" ? "" : "sound"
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
