import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

// One notification, used by the popups and the control center.
Rectangle {
    id: notice

    required property var modelData
    readonly property bool critical: modelData?.urgency === NotificationUrgency.Critical
    readonly property var buttons: modelData?.actions.filter(a => a.identifier !== "default" && a.text !== "") ?? []
    readonly property alias hovered: hover.hovered
    readonly property string picture: {
        if (!modelData) return "";
        if (modelData.image) return modelData.image;
        const name = modelData.appIcon
            || DesktopEntries.heuristicLookup(modelData.desktopEntry || modelData.appName)?.icon || "";
        return name.startsWith("/") ? "file://" + name
             : name.includes("://") ? name
             : name ? Quickshell.iconPath(name, true) : "";
    }

    implicitHeight: content.implicitHeight + 24
    radius: 6
    color: Theme.colors.bg

    HoverHandler { id: hover }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton) notice.modelData.dismiss();
            else Notifs.open(notice.modelData);
        }
    }

    ClippingRectangle {
        id: icon
        visible: notice.picture !== ""
        x: 12
        y: 12
        width: visible ? 30 : 0
        height: 30
        radius: 6
        color: "transparent"

        Image {
            anchors.fill: parent
            source: notice.picture
            sourceSize { width: 60; height: 60 }
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    Column {
        id: content
        x: icon.visible ? 54 : 12
        y: 12
        width: parent.width - x - 12
        spacing: 4

        Item {
            width: parent.width
            height: summary.implicitHeight

            Text {
                id: summary
                width: parent.width - arrived.implicitWidth - 8
                text: notice.modelData?.summary || notice.modelData?.appName || ""
                textFormat: Text.PlainText
                color: notice.critical ? Theme.colors.error : Theme.colors.fg
                font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                id: arrived
                anchors.right: parent.right
                anchors.baseline: summary.baseline
                text: Notifs.times[notice.modelData?.id] ?? ""
                color: Theme.colors.outlineSoft
                font { family: Theme.fontFamily; pixelSize: 12 }
            }
        }

        Text {
            visible: text !== ""
            width: parent.width
            text: (notice.modelData?.body ?? "").replace(/<[^>]*>/g, "").trim()
            textFormat: Text.PlainText
            color: Theme.colors.fgMuted
            font { family: Theme.fontFamily; pixelSize: 12 }
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: 3
        }

        Flow {
            visible: notice.buttons.length > 0
            width: parent.width
            topPadding: 4
            spacing: 4

            Repeater {
                model: notice.buttons

                Rectangle {
                    required property var modelData
                    width: Math.min(label.implicitWidth + 24, content.width)
                    height: 26
                    radius: 6
                    color: press.containsMouse ? Theme.colors.primary : Qt.lighter(Theme.colors.bg, 1.6)
                    Behavior on color { ColorAnimation { duration: 160 } }

                    Text {
                        id: label
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - 16)
                        text: modelData.text
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: press.containsMouse ? Theme.colors.primaryText : Theme.colors.fg
                        font { family: Theme.fontFamily; pixelSize: 12 }
                    }

                    MouseArea {
                        id: press
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: modelData.invoke()
                    }
                }
            }
        }
    }
}
