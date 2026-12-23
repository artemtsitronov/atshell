import QtQuick
import QtQuick.Effects

// A white svg from icons/, tinted to any colour.
Item {
    id: icon

    property string name
    property color color: Theme.colors.fg
    property real size: 20

    width: size
    height: size

    Image {
        id: image
        anchors.fill: parent
        visible: false
        source: icon.name ? Qt.resolvedUrl("icons/" + icon.name + ".svg") : ""
        sourceSize { width: 64; height: 64 }
        mipmap: true
    }

    MultiEffect {
        anchors.fill: parent
        source: image
        colorization: 1
        colorizationColor: icon.color
    }
}
