import QtQuick

Tile {
    id: tile

    clip: true

    // says why there is nothing to read
    Column {
        anchors.centerIn: parent
        visible: Music.lines.length === 0
        spacing: 8

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: Music.player ? "lyrics" : "music_note"
            size: 30
            color: Theme.colors.outlineSoft
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Music.player ? (Music.searching ? "Looking for lyrics" : "No lyrics") : "Nothing playing"
            color: Theme.colors.fgMuted
            font { family: Theme.fontFamily; pixelSize: 12 }
        }
    }

    ListView {
        id: list
        x: 16
        y: 12
        width: parent.width - 32
        height: parent.height - 24
        clip: true
        spacing: 4
        model: Music.lines
        currentIndex: Music.line
        boundsBehavior: Flickable.StopAtBounds

        // a new model resets the view, so find the line again
        onModelChanged: Qt.callLater(() => {
            currentIndex = Qt.binding(() => Music.line);
            positionViewAtIndex(Math.max(0, Music.line), ListView.Center);
        })

        // keep the current line in the middle
        highlightRangeMode: Music.synced ? ListView.ApplyRange : ListView.NoHighlightRange
        preferredHighlightBegin: height / 2 - 10
        preferredHighlightEnd: height / 2 + 10
        highlightMoveDuration: 300

        delegate: Text {
            required property int index
            required property var modelData
            readonly property bool current: index === Music.line

            width: ListView.view.width
            text: modelData.text
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: current ? Theme.colors.primary : Theme.colors.fgMuted
            opacity: current || !Music.synced ? 1 : 0.5
            font { family: Theme.fontFamily; pixelSize: 14; weight: Font.Bold }

            Behavior on color { ColorAnimation { duration: 160 } }
            Behavior on opacity { NumberAnimation { duration: 160 } }

            MouseArea {
                anchors.fill: parent
                enabled: Music.synced && (Music.player?.canSeek ?? false)
                onClicked: Music.player.position = modelData.time
            }
        }
    }
}
