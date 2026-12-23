import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick

ShellRoot {
  Wallpaper {}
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

          PillContent {
            Item {
              id: spaces
              readonly property int cell: 30
              readonly property int current:
                Math.max(0, Math.min(9, (Hyprland.focusedWorkspace?.id ?? 1) - 1))

              anchors.centerIn: parent
              width: cell
              height: cell * 10

              // active workspace
              HoverBlob {
                width: spaces.cell
                height: parent.height
                cell: spaces.cell
                index: spaces.current
                color: Theme.colors.primary
                strength: 1
                shown: true
                tailSpeed: 10
              }

              // hover
              HoverBlob {
                width: spaces.cell
                height: parent.height
                cell: spaces.cell
                index: mouse.hovered
                color: Theme.colors.primary
                shown: mouse.containsMouse
                tailSpeed: 12
              }

              Column {
                Repeater {
                  model: 10

                  Item {
                    required property int index
                    readonly property var ws: Hyprland.workspaces.values.find(w => w.id === index + 1)
                    readonly property var win: ws?.toplevels.values[0] ?? null
                    readonly property string appId: win?.wayland?.appId ?? ""

                    width: spaces.cell
                    height: spaces.cell

                    Rectangle {
                      readonly property bool isHovered: mouse.containsMouse && mouse.hovered === index

                      anchors.centerIn: parent
                      visible: appId === ""
                      width: isHovered ? 12 : 6
                      height: width
                      radius: width / 2
                      color: index === spaces.current ? Theme.colors.primaryText
                           : isHovered ? Theme.colors.fg
                           : Theme.colors.outlineSoft

                      Behavior on width { NumberAnimation { duration: 150 } }
                    }

                    ClippingRectangle {
                      anchors.centerIn: parent
                      width: 20
                      height: 20
                      radius: width / 2
                      color: "transparent"
                      visible: appId !== ""

                      IconImage {
                        anchors.fill: parent
                        source: appId
                          ? Quickshell.iconPath(DesktopEntries.heuristicLookup(appId)?.icon ?? appId,
                                                "application-x-executable")
                          : ""
                      }
                    }
                  }
                }
              }
            }

            MouseArea {
              id: mouse
              anchors.fill: parent
              hoverEnabled: true

              property int hovered: 0

              function cellAt(py) {
                return Math.floor((py - spaces.y) / spaces.cell)
              }

              function follow(py) {
                const i = cellAt(py)
                if (i >= 0 && i < 10) hovered = i
              }

              onEntered: follow(mouseY)
              onPositionChanged: event => follow(event.y)

              onClicked: event => {
                const i = cellAt(event.y)
                if (i < 0 || i >= 10) return
                Hyprland.dispatch(Hyprland.usingLua
                  ? `hl.dsp.focus({ workspace = ${i + 1} })`
                  : `workspace ${i + 1}`)
              }
            }
          }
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
