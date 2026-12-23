import Quickshell
import QtQuick

ShellRoot {
  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: window
      required property var modelData
      screen: modelData

      anchors { top: true; bottom: true; right: true }
      implicitWidth: 42 + 8
      color: "transparent"

      Item {
        id: bar
        anchors { fill: parent; topMargin: 8; bottomMargin: 8; rightMargin: 8 }

        Rectangle {
          anchors.fill: parent
          radius: 14
          color: Theme.colors.bg
        }
      }
    }
  }
}
