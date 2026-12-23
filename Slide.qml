import QtQuick

Item {
    id: slide

    property real value: 0
    property real gap: 4            // space between filled and empty parts
    property color track: Theme.colors.bg   // the empty part
    signal moved(real position)
    signal released

    height: 8

    Rectangle {
        id: filled
        width: slide.width * Math.max(0, Math.min(1, slide.value))
        height: parent.height
        radius: 4
        color: Theme.colors.fg

        Behavior on width {
            NumberAnimation {duration: 160; easing.type: Easing.OutCubic}

        }
    }

    Rectangle {
        // no gap when the slider is empty
        x: filled.width + Math.min(slide.gap, filled.width)
        width: Math.max(0, slide.width - x)
        height: parent.height
        radius: 4
        color: slide.track

    }

    MouseArea {
        anchors.fill: parent
        anchors.topMargin: -10
        anchors.bottomMargin: -10
        onPressed: mouse => slide.moved(Math.max(0, Math.min(1, mouse.x / slide.width)))
        onPositionChanged: mouse => slide.moved(Math.max(0, Math.min(1, mouse.x / slide.width)))
        onReleased: slide.released()
    }
}
