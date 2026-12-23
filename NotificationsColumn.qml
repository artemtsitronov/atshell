import QtQuick
import Quickshell

// Sits beside the panel, on nothing but the blurred screen.
Item {
    id: column

    property real reveal: 0

    visible: reveal > 0
    enabled: reveal > 0.9
    opacity: reveal
    transform: Translate { x: 42 * (1 - column.reveal) }

    Rectangle {
        id: header
        width: column.width
        height: 42
        radius: 6
        color: Theme.colors.bg

        Text {
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            text: "Notifications"
            color: Theme.colors.fg
            font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
        }

        Text {
            anchors.right: actions.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: Notifs.all.length > 0 ? Notifs.all.length : "None"
            color: Theme.colors.fgMuted
            font { family: Theme.fontFamily; pixelSize: 12 }
        }

        Buttons {
            id: actions
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            icons: [Notifs.muted ? "notifications_off" : "notifications", "clear_all"]
            onPressed: index => {
                if (index === 0) Notifs.muted = !Notifs.muted;
                else Notifs.clear();
            }
        }
    }

    ListView {
        id: list
        anchors.top: header.bottom
        anchors.topMargin: 8
        width: column.width
        height: parent.height - header.height - 8
        clip: true
        spacing: 8
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Notifs.all }
        delegate: Notice { width: ListView.view.width }

        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 180 } }
        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 140 } }
        displaced: Transition {
            NumberAnimation { property: "y"; duration: 260; easing.type: Easing.OutCubic }
            NumberAnimation { property: "opacity"; to: 1; duration: 180 }
        }
    }
}
