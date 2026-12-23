import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Services.UPower

// Your wallpaper and a clock. Touch anything and the glass frosts over, and the
// pills for the password come out.
Item {
    id: view

    required property var auth
    property bool awake: false
    readonly property bool busy: awake || auth.password !== "" || auth.checking || auth.trouble !== ""
    readonly property int gap: 6

    // for FrostPass
    property real strength: 26
    property real tint: 0.25
    readonly property real solid: width
    property real amount: busy && !auth.leaving ? 1 : 0
    Behavior on amount { NumberAnimation { duration: 460; easing.type: Easing.OutCubic } }

    property real shown: 0          // the whole thing, in and out
    Behavior on shown { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
    Component.onCompleted: shown = 1
    Connections {
        target: view.auth
        function onLeavingChanged() { if (view.auth.leaving) view.shown = 0; }
        function onCleared() { input.text = ""; }
        function onRefused() { shake.restart(); view.wake(); }
    }

    function wake() { awake = true; sleepy.restart(); }
    Timer { id: sleepy; interval: 8000; onTriggered: { view.awake = false; view.auth.trouble = ""; } }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Image {
        id: wall
        anchors.fill: parent
        source: Theme.wallpaper
        fillMode: Image.PreserveAspectCrop
        sourceSize { width: view.width; height: view.height }
        asynchronous: true
    }
    ShaderEffectSource { id: still; sourceItem: wall; visible: false; mipmap: true }
    FrostPass { id: across; visible: false; source: still; glass: view; direction: Qt.vector2d(1, 0) }
    FrostPass { visible: view.amount > 0; source: across; glass: view; direction: Qt.vector2d(0, 1) }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        property point last: Qt.point(-1, -1)
        onPositionChanged: event => {
            if (last.x >= 0 && Math.abs(event.x - last.x) + Math.abs(event.y - last.y) > 2) view.wake();
            last = Qt.point(event.x, event.y);
        }
        onClicked: { view.wake(); input.forceActiveFocus(); }
    }

    component Pill: Rectangle {
        width: parent.width
        radius: view.gap
        color: Theme.colors.bg
    }

    Column {
        id: pills
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: shake.offset
        anchors.verticalCenter: parent.verticalCenter
        width: 372
        spacing: view.gap
        opacity: view.shown
        transform: Translate { y: 14 * (1 - view.shown) }

        // the clock of the bar, only bigger
        Pill {
            height: time.implicitHeight + 40
            topLeftRadius: 14
            topRightRadius: 14

            Column {
                id: time
                anchors.centerIn: parent
                spacing: -34
                Repeater {
                    model: ["HH", "mm"]
                    Text {
                        required property string modelData
                        text: Qt.formatDateTime(clock.date, modelData)
                        color: modelData === "HH" ? Theme.colors.fg : Theme.colors.primary
                        font { family: Theme.fontFamily; pixelSize: 128; weight: Font.DemiBold }
                    }
                }
            }
        }

        Pill {
            height: 42
            readonly property real out: 1 - view.amount     // the last pill while nothing else is out
            bottomLeftRadius: 6 + 8 * out
            bottomRightRadius: 6 + 8 * out
            Text {
                anchors.centerIn: parent
                text: Qt.formatDateTime(clock.date, "dddd d MMMM")
                color: Theme.colors.fgMuted
                font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
            }
        }

        // password
        Pill {
            height: 56
            opacity: view.amount
            transform: Translate { y: -14 * (1 - view.amount) }
            color: view.auth.trouble !== "" ? Theme.colors.error : Theme.colors.bg
            Behavior on color { ColorAnimation { duration: 160 } }

            Icon {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                name: "lock"
                color: view.auth.trouble !== "" ? Theme.colors.errorText : Theme.colors.fg
            }

            Text {
                x: 56
                width: parent.width - x - 18
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: view.auth.trouble || "Password"
                elide: Text.ElideRight
                color: view.auth.trouble !== "" ? Theme.colors.errorText : Theme.colors.fgMuted
                font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
            }

            // a dot for every letter, they arrive like the workspace dots grow
            Row {
                id: dots
                x: 56
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Repeater {
                    model: Math.min(input.text.length, 18)
                    Item {
                        id: dot
                        width: 10
                        height: 10
                        property real size: 0
                        Component.onCompleted: size = 10
                        Behavior on size { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                        Rectangle {
                            anchors.centerIn: parent
                            width: dot.size
                            height: width
                            radius: width / 2
                            color: view.auth.checking ? Theme.colors.fg : Theme.colors.primary
                        }
                    }
                }
                SequentialAnimation on opacity {
                    running: view.auth.checking
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) dots.opacity = 1
                    NumberAnimation { to: 0.4; duration: 340; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 340; easing.type: Easing.InOutSine }
                }
            }

            TextInput {
                id: input
                width: 1
                opacity: 0
                focus: true
                echoMode: TextInput.Password
                enabled: !view.auth.leaving
                readOnly: view.auth.checking
                maximumLength: 512
                Component.onCompleted: forceActiveFocus()
                onTextChanged: {
                    if (view.auth.password !== text) view.auth.password = text;
                    if (text !== "") { view.auth.trouble = ""; view.wake(); }
                }
                onAccepted: view.auth.submit()
                Keys.onPressed: event => {
                    view.wake();
                    if (event.key === Qt.Key_Escape) { text = ""; event.accepted = true; }
                    if (event.key === Qt.Key_CapsLock) Levels.readCaps();
                }
            }
        }

        // battery, network, caps lock
        Pill {
            height: 42
            bottomLeftRadius: 14
            bottomRightRadius: 14
            opacity: view.amount
            transform: Translate { y: -28 * (1 - view.amount) }

            Row {
                anchors.centerIn: parent
                spacing: 20
                Repeater {
                    model: [
                        UPower.displayDevice.isLaptopBattery ? {
                            icon: UPower.onBattery ? "battery_full" : "battery_charging_full",
                            text: Math.round(UPower.displayDevice.percentage * 100) + "%" } : null,
                        { icon: Wifi.on ? "wifi" : "wifi_off", text: Wifi.label },
                        Levels.caps ? { icon: "keyboard_capslock", text: "Caps" } : null
                    ].filter(Boolean)

                    Row {
                        required property var modelData
                        spacing: 6
                        Icon { name: modelData.icon; size: 16; color: Theme.colors.fgMuted; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            width: Math.min(implicitWidth, 130)
                            elide: Text.ElideRight
                            text: modelData.text
                            textFormat: Text.PlainText
                            color: Theme.colors.fgMuted
                            font { family: Theme.fontFamily; pixelSize: 12 }
                        }
                    }
                }
            }
        }
    }

    // no
    SequentialAnimation {
        id: shake
        property real offset: 0
        NumberAnimation { target: shake; property: "offset"; to: 14; duration: 60; easing.type: Easing.OutSine }
        NumberAnimation { target: shake; property: "offset"; to: -10; duration: 90; easing.type: Easing.InOutSine }
        NumberAnimation { target: shake; property: "offset"; to: 6; duration: 80; easing.type: Easing.InOutSine }
        NumberAnimation { target: shake; property: "offset"; to: 0; duration: 80; easing.type: Easing.InOutSine }
    }

    OsdPill {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
    }
}
