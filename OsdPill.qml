import QtQuick

// The pill that shows a level for a moment.
Rectangle {
    id: pill

    property real reveal: Levels.shown ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    width: Levels.label !== "" ? words.implicitWidth + 68 : 280
    height: 42
    radius: 14
    color: Theme.colors.bg
    visible: reveal > 0
    opacity: reveal
    transform: Translate { y: 14 * (1 - pill.reveal) }
    Behavior on width { enabled: pill.reveal > 0; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    Icon {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        name: Levels.icon
    }

    Text {
        id: words
        x: 48
        anchors.verticalCenter: parent.verticalCenter
        visible: Levels.label !== ""
        text: Levels.label
        color: Theme.colors.fg
        font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
    }

    Slide {
        visible: Levels.label === ""
        x: 48
        width: parent.width - x - 60
        anchors.verticalCenter: parent.verticalCenter
        enabled: false
        track: Qt.lighter(Theme.colors.bg, 1.6)
        value: Levels.value
    }

    Text {
        visible: Levels.label === ""
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(Levels.value * 100)
        color: Levels.value > 1.005 ? Theme.colors.error : Theme.colors.fg
        font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
    }
}
