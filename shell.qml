import Quickshell
import QtQuick

ShellRoot {
  component Pill: Rectangle {
    width: parent.width
    radius: 14
    color: Theme.colors.bg
  }

  component PillContent: Item {
    anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
    width: 42
  }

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

        Pill {
          id: controlPillTop
          anchors.top: parent.top
          height: 42
          bottomLeftRadius: 6
          bottomRightRadius: 6

          PillContent {
            Grid {
              anchors.centerIn: parent
              columns: 2
              spacing: 4

              Repeater {
                model: 4

                Rectangle {
                  width: 7
                  height: 7
                  radius: 2
                  color: Theme.colors.outlineSoft
                }
              }
            }
          }
        }

        Pill {
          id: statsPill
          anchors { top: controlPillTop.bottom; topMargin: 6 }
          height: 110
          radius: 6
        }

        Pill {
          anchors {
            top: statsPill.bottom
            topMargin: 6
            bottom: clockPill.top
            bottomMargin: 6
          }
          radius: 6
        }

        Pill {
          id: clockPill
          anchors { bottom: controlPill.top; bottomMargin: 6 }
          height: 72
          radius: 6
        }

        Pill {
          id: controlPill
          anchors.bottom: parent.bottom
          height: 42
          topLeftRadius: 6
          topRightRadius: 6

          PillContent {
            Grid {
              anchors.centerIn: parent
              columns: 2
              spacing: 4

              Repeater {
                model: 4

                Rectangle {
                  width: 7
                  height: 7
                  radius: 2
                  color: Theme.colors.outlineSoft
                }
              }
            }
          }
        }
      }
    }
  }
}
