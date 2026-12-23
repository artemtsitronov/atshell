import QtQuick
import Quickshell
import Quickshell.Widgets

// What the selected thing looks like.
Item {
    id: view

    property var item: null
    readonly property var info: item?.kind === "file" && Search.previewed === item.path ? Search.preview : null
    readonly property bool picture: item?.kind === "file" && item.icon === "image"

    function size(bytes) {
        if (bytes < 1024) return bytes + " B";
        const units = ["KB", "MB", "GB", "TB"];
        let n = bytes / 1024, at = 0;
        while (n >= 1000 && at < 3) { n /= 1024; at++; }
        return n.toFixed(n < 10 ? 1 : 0) + " " + units[at];
    }

    function ago(seconds) {
        const steps = [[60, "minute"], [3600, "hour"], [86400, "day"], [2592000, "month"], [31536000, "year"]];
        let out = "just now";
        for (const [length, name] of steps) {
            const n = Math.floor(seconds / length);
            if (n > 0) out = n + " " + name + (n > 1 ? "s" : "") + " ago";
        }
        return out;
    }

    clip: true

    // apps, windows, commands
    Column {
        visible: view.item !== null && view.item.kind !== "file" && view.item.kind !== "clip"
        anchors.centerIn: parent
        width: parent.width
        spacing: 12

        IconImage {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: (view.item?.image ?? "") !== ""
            implicitSize: 72
            asynchronous: true
            source: visible ? Quickshell.iconPath(view.item.image, "application-x-executable") : ""
        }
        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: (view.item?.icon ?? "") !== ""
            name: view.item?.icon ?? ""
            size: 60
            color: Theme.colors.primary
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: view.item?.title ?? ""
            textFormat: Text.PlainText
            color: Theme.colors.fg
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            font { family: Theme.fontFamily; pixelSize: 20; weight: Font.DemiBold }
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: view.item?.text || view.item?.detail || ""
            textFormat: Text.PlainText
            color: Theme.colors.fgMuted
            wrapMode: Text.Wrap
            maximumLineCount: 4
            elide: Text.ElideRight
            font { family: Theme.fontFamily; pixelSize: 12 }
        }
    }

    // files and the clipboard
    Text {
        id: facts
        visible: view.info !== null
        width: parent.width
        text: !view.info ? "" : view.info.kind === "gone" ? "This is gone"
            : (view.info.kind === "folder" ? "" : view.size(view.info.size) + ", ") + "changed " + view.ago(view.info.age)
        color: Theme.colors.fgMuted
        elide: Text.ElideRight
        font { family: Theme.fontFamily; pixelSize: 12 }
    }

    ClippingRectangle {
        visible: view.picture
        y: 26
        width: parent.width
        height: Math.min(parent.height - y, photo.implicitHeight > 0 ? width * photo.implicitHeight / photo.implicitWidth : width * 0.6)
        radius: 6
        color: Qt.lighter(Theme.colors.bg, 1.6)
        Image {
            id: photo
            anchors.fill: parent
            source: view.picture ? "file://" + view.item.path.split("/").map(encodeURIComponent).join("/") : ""
            sourceSize.width: 640
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
    }

    Rectangle {
        visible: !view.picture && body.text !== ""
        y: view.info ? 26 : 0
        width: parent.width
        height: parent.height - y
        radius: 6
        color: Qt.lighter(Theme.colors.bg, 1.6)
        clip: true
        Text {
            id: body
            x: 12
            y: 12
            width: parent.width - 24
            height: parent.height - 24
            clip: true
            text: view.item?.kind === "clip" ? view.item.text : view.info?.text ?? ""
            textFormat: Text.PlainText
            wrapMode: view.item?.kind === "clip" ? Text.Wrap : Text.NoWrap
            color: Theme.colors.fgMuted
            font { family: Theme.fontFamily; pixelSize: 10 }
        }
    }
}
