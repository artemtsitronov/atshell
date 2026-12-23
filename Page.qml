import QtQuick

// A page in the panel: a header with a way back, and whatever is inside.
Item {
    id: page

    property string title
    property string status
    property var icons: []
    default property alias content: body.data
    signal back
    signal pressed(int index)

    Buttons {
        id: arrow
        x: 8
        y: 8
        icons: ["chevron_left"]
        onPressed: page.back()
    }

    Text {
        id: name
        x: 44
        anchors.verticalCenter: arrow.verticalCenter
        text: page.title
        color: Theme.colors.fg
        font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
    }

    Text {
        anchors.left: name.right
        anchors.leftMargin: 12
        anchors.right: actions.left
        anchors.rightMargin: 8
        anchors.verticalCenter: arrow.verticalCenter
        text: page.status
        horizontalAlignment: Text.AlignRight
        color: Theme.colors.fgMuted
        elide: Text.ElideRight
        font { family: Theme.fontFamily; pixelSize: 12 }
    }

    Buttons {
        id: actions
        anchors.right: parent.right
        anchors.rightMargin: 8
        y: 8
        icons: page.icons
        onPressed: index => page.pressed(index)
    }

    Item {
        id: body
        anchors.fill: parent
        anchors { topMargin: 46; leftMargin: 8; rightMargin: 8; bottomMargin: 8 }
    }
}
