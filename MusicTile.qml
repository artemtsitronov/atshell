import QtQuick
import Quickshell.Widgets

Tile {
    id: tile

    property real seek: -1          // where the slider is held, -1 when it is not
    readonly property var player: Music.player

    height: player ? 128 : 0
    clip: true
    Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    Item {
        visible: tile.player !== null
        x: 16
        y: 12
        width: parent.width - 32
        height: 104

        ClippingRectangle {
            id: cover
            width: 84
            height: 84
            radius: 6
            color: Theme.colors.bg

            Icon {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                name: "music_note"
                size: 30
                color: Theme.colors.outlineSoft
            }

            Image {
                id: art
                anchors.fill: parent
                source: tile.player?.trackArtUrl ?? ""
                sourceSize { width: 168; height: 168 }
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }

        Column {
            id: labels
            x: cover.width + 16
            width: parent.width - x
            spacing: 4
            Text {
                width: parent.width
                text: Music.title || tile.player?.identity || ""
                textFormat: Text.PlainText
                color: Theme.colors.fg
                font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: Music.artist || tile.player?.identity || ""
                textFormat: Text.PlainText
                color: Theme.colors.fgMuted
                font { family: Theme.fontFamily; pixelSize: 14 }
                elide: Text.ElideRight
            }
        }

        Buttons {
            id: controls
            x: labels.x - 5         // the icon lines up with the text, not its cell
            anchors.bottom: cover.bottom
            icons: ["skip_previous", tile.player?.isPlaying ? "pause" : "play_arrow", "skip_next"]
            onPressed: index => {
                if (index === 0 && tile.player.canGoPrevious) tile.player.previous();
                if (index === 1 && tile.player.canTogglePlaying) tile.player.togglePlaying();
                if (index === 2 && tile.player.canGoNext) tile.player.next();
            }
        }

        Text {
            visible: Music.length > 0
            anchors.right: parent.right
            anchors.verticalCenter: controls.verticalCenter
            text: Music.clock(tile.seek >= 0 ? tile.seek * Music.length : Music.position) + " / " + Music.clock(Music.length)
            color: Theme.colors.outlineSoft
            font { family: Theme.fontFamily; pixelSize: 12 }
        }

        Slide {
            anchors.bottom: parent.bottom
            width: parent.width
            enabled: tile.player?.canSeek ?? false
            value: tile.seek >= 0 ? tile.seek
                 : Music.length > 0 ? Music.position / Music.length : 0
            onMoved: position => tile.seek = position
            onReleased: {
                if (tile.player && Music.length > 0)
                    tile.player.position = tile.seek * Music.length;
                tile.seek = -1;
            }
        }
    }
}
