import QtQuick

// One line on a page: icon, name, detail, and maybe a button on the right.
Rectangle {
    id: row

    property string icon
    property string title
    property string detail
    property bool active: false
    property bool problem: false
    property string button          // icon name, empty for none
    property bool armed: false      // the button asks for a second click
    default property alias extra: more.data
    signal clicked
    signal buttonClicked

    readonly property color ink: active ? Theme.colors.primaryText : Theme.colors.fg

    implicitHeight: 56 + (more.height > 0 ? more.height + 12 : 0)
    radius: 6
    color: active ? Theme.colors.primary : Theme.colors.bg
    clip: true

    Behavior on color { ColorAnimation { duration: 160 } }
    Behavior on implicitHeight { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    Timer { running: row.armed; interval: 3000; onTriggered: row.armed = false }

    MouseArea {
        id: mouse
        width: parent.width
        height: 56
        hoverEnabled: true
        onClicked: row.clicked()
    }

    Item {
        x: 12
        width: 28
        height: 56
        Icon {
            anchors.centerIn: parent
            name: row.icon
            color: row.ink
            size: mouse.containsMouse ? 26 : 22
            Behavior on size { NumberAnimation { duration: 150 } }
        }
    }

    Column {
        x: 52
        y: (56 - height) / 2
        width: parent.width - x - (row.button !== "" ? 50 : 12)
        spacing: 2
        Text {
            width: parent.width
            text: row.title
            textFormat: Text.PlainText
            color: row.ink
            font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
            elide: Text.ElideRight
        }
        Text {
            visible: text !== ""
            width: parent.width
            text: row.armed ? "Click again to forget" : row.detail
            textFormat: Text.PlainText
            color: row.active ? row.ink : row.problem || row.armed ? Theme.colors.error : Theme.colors.fgMuted
            font { family: Theme.fontFamily; pixelSize: 12 }
            elide: Text.ElideRight
        }
    }

    Item {
        visible: row.button !== ""
        anchors.right: parent.right
        anchors.rightMargin: 8
        width: 36
        height: 56
        Icon {
            anchors.centerIn: parent
            name: row.button
            color: row.armed ? Theme.colors.error : row.ink
            opacity: press.containsMouse || row.armed ? 1 : 0.5
            size: press.containsMouse ? 22 : 18
            Behavior on size { NumberAnimation { duration: 150 } }
            Behavior on opacity { NumberAnimation { duration: 150 } }
        }
        MouseArea {
            id: press
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                if (!row.armed) { row.armed = true; return; }
                row.armed = false;
                row.buttonClicked();
            }
        }
    }

    Item {
        id: more
        x: 12
        y: 56
        width: parent.width - 24
        height: childrenRect.height
    }
}
