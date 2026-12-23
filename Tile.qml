import QtQuick

Rectangle {
    id: tile

    property real reveal: 0         // 0 hidden, 1 shown (whole panel)
    property int order: 0           // later tiles start slightly later
    property bool active: false

    readonly property int last: 11  // order of the last tile
    readonly property real stagger: 0.36 / last
    readonly property real shown:
        Math.max(0, Math.min(1, reveal * (1 + last * stagger) - order * stagger))

    visible: shown > 0
    enabled: reveal > 0.9
    opacity: shown
    radius: 6
    color: active ? Theme.colors.primary : Qt.lighter(Theme.colors.bg, 1.6)

    transform: Translate { y: 14 * (1 - tile.shown) }

    Behavior on color { ColorAnimation {duration: 160} }
}
