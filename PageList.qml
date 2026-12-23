import QtQuick
import Quickshell

// The scrolling list on a page.
ListView {
    id: list

    property var values: []
    property string empty           // shown when there is nothing

    clip: true
    spacing: 8
    boundsBehavior: Flickable.StopAtBounds
    model: ScriptModel { values: list.values }

    // new rows above should not push the first one out of view
    property bool atTop: true
    onMovementEnded: atTop = atYBeginning
    onValuesChanged: if (atTop) stay.restart()
    Timer { id: stay; interval: 20; onTriggered: if (!list.moving) list.positionViewAtBeginning() }

    add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 180 } }
    remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 140 } }
    move: Transition { NumberAnimation { property: "y"; duration: 260; easing.type: Easing.OutCubic } }
    displaced: Transition {
        NumberAnimation { property: "y"; duration: 260; easing.type: Easing.OutCubic }
        NumberAnimation { property: "opacity"; to: 1; duration: 180 }
    }

    Text {
        anchors.centerIn: parent
        visible: list.count === 0
        text: list.empty
        color: Theme.colors.fgMuted
        font { family: Theme.fontFamily; pixelSize: 12 }
    }
}
