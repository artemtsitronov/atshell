pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  readonly property alias colors: adapter
  readonly property string fontFamily: "JetBrainsMono Nerd Font"
  readonly property string wallpaper: adapter.wallpaper ? "file://" + adapter.wallpaper : ""

  FileView {
    path: Qt.resolvedUrl("colors.json")
    watchChanges: true
    onFileChanged: reload()

    JsonAdapter {
      id: adapter
      property string wallpaper: ""
      property color bg: "#141218"
      property color bgLow: "#1d1b20"
      property color bgMid: "#211f26"
      property color bgHigh: "#2b2930"
      property color fg: "#e6e0e9"
      property color fgMuted: "#cac4d0"
      property color primary: "#d0bcff"
      property color primaryText: "#381e72"
      property color primaryContainer: "#4f378b"
      property color primaryContainerText: "#eaddff"
      property color secondary: "#ccc2dc"
      property color secondaryText: "#332d41"
      property color tertiary: "#efb8c8"
      property color tertiaryText: "#492532"
      property color error: "#f2b8b5"
      property color errorText: "#601410"
      property color outline: "#938f99"
      property color outlineSoft: "#49454f"
      property color shadow: "#000000"
    }
  }
}
