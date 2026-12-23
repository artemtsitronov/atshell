import Quickshell
import QtQuick

ShellRoot {
  SystemClock { id: clock; precision: SystemClock.Minutes }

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
          height: stats.implicitHeight + 20
          radius: 6

          PillContent {
            Stats {
              id: stats
              anchors.centerIn: parent
            }
          }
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
          height: time.implicitHeight + 24
          radius: 6

          PillContent {
            Column {
              id: time
              anchors.centerIn: parent
              spacing: -5

              Text {
                color: Theme.colors.fg
                text: Qt.formatDateTime(clock.date, "HH")
                font { family: Theme.fontFamily; pixelSize: 20; weight: Font.DemiBold }
              }

              Text {
                color: Theme.colors.fg
                text: Qt.formatDateTime(clock.date, "mm")
                font { family: Theme.fontFamily; pixelSize: 20; weight: Font.DemiBold }
              }
            }
          }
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
