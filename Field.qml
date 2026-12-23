import QtQuick

// A text field with a confirm button.
Rectangle {
    id: field

    property string hint
    property bool secret: false
    signal accepted(string text)
    signal cancelled

    height: 36
    radius: 6
    color: Qt.lighter(Theme.colors.bg, 1.6)

    Component.onCompleted: input.forceActiveFocus()

    Text {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text === ""
        text: field.hint
        color: Theme.colors.fgMuted
        opacity: 0.6
        font { family: Theme.fontFamily; pixelSize: 12 }
    }

    TextInput {
        id: input
        x: 12
        width: parent.width - 24 - buttons.width
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        color: Theme.colors.fg
        selectionColor: Theme.colors.primary
        selectedTextColor: Theme.colors.primaryText
        font { family: Theme.fontFamily; pixelSize: 14 }
        echoMode: field.secret && !buttons.peek ? TextInput.Password : TextInput.Normal
        onAccepted: if (text !== "") field.accepted(text)
        Keys.onEscapePressed: field.cancelled()
    }

    Buttons {
        id: buttons
        property bool peek: false
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        icons: field.secret ? [peek ? "visibility_off" : "visibility", "check"] : ["check"]
        onPressed: index => {
            if (index === icons.length - 1) input.accepted();
            else peek = !peek;
        }
    }
}
