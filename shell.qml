import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick

ShellRoot {
  Wallpaper {}
  SystemClock { id: clock; precision: SystemClock.Minutes }

  // bound to SUPER + Space in ~/.config/hypr/custom/keybinds.lua
  GlobalShortcut {
    name: "controlCenter"
    description: "Toggle the control center"
    onPressed: Tools.togglePanel()
  }

  Launcher {}
  Osd {}

  // hypridle asks for this one, when idle, before sleep and on SUPER + L
  GlobalShortcut {
    name: "lock"
    description: "Lock the screen"
    onPressed: Tools.lock()
  }

  // bound to the key itself in ~/.config/hypr/custom/keybinds.lua
  GlobalShortcut {
    name: "capsLock"
    description: "Show caps lock"
    onPressed: Levels.readCaps()
  }

  component Pill: Rectangle {
    width: parent.width
    radius: 14
    color: Theme.colors.bg
  }

  component PillContent: Item {
    anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
    width: 42
  }

  component Trail: Rectangle {
    property int index
    property int cell: 26
    property real lead: index       // fast end
    property real follow: index     // slow end

    Behavior on lead { NumberAnimation { duration: 100; easing.type: Easing.OutSine } }
    Behavior on follow { NumberAnimation { duration: 300; easing.type: Easing.OutSine } }

    x: 2
    y: Math.min(lead, follow) * cell + 2
    width: cell - 4
    height: Math.abs(lead - follow) * cell + cell - 4
    radius: width / 2
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: window
      required property var modelData
      screen: modelData

      property bool open: false
      onOpenChanged: Tools.panelOpen = open
      readonly property int panelWidth: 372
      readonly property int notificationsWidth: 340   // 324 and 8 on both sides

      anchors { top: true; bottom: true; right: true }
      implicitWidth: screen.width   // the frost covers everything, clicks still go through
      exclusionMode: ExclusionMode.Normal
      exclusiveZone: 42 + 8
      color: "transparent"

      // only while there is something to type into
      WlrLayershell.keyboardFocus: control.typing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

      mask: Region {
        item: bar
        Region { item: popups }
        Region { item: backdrop }
      }

      Connections {
        target: Tools
        function onClosePanel() { window.open = false }
        function onShowPage(name) {
          if (Hyprland.focusedMonitor?.name !== window.modelData.name) return
          closeTimer.stop()
          window.open = true
          control.page = name
        }
        function onTogglePanel() {
          closeTimer.stop()
          window.open = !window.open && Hyprland.focusedMonitor?.name === window.modelData.name
        }
      }

      IdleInhibitor {
        window: window
        enabled: Tools.awake
      }

      Timer {
        id: closeTimer
        interval: 250
        onTriggered: if (!control.typing) window.open = false
      }

      Frost {
        anchors.fill: parent
        screen: window.modelData
        open: window.open
        solid: scene.width + 8
      }

      Item {
        id: scene
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right; margins: 8 }
        width: window.panelWidth + window.notificationsWidth

        HoverHandler {
          onHoveredChanged: {
            if (hovered) closeTimer.stop()
            else closeTimer.restart()
          }
        }

        property real fuse: 0       // pills -> one pill
        property real expand: 0     // bar width -> panel width
        property real pillFade: 1   // opacity of the pills' contents
        property real reveal: 0     // control tiles

        readonly property real gap: 6 * (1 - fuse)
        readonly property real innerRadius: 6 * (1 - fuse)

        states: State {
          name: "open"
          when: window.open
          PropertyChanges {
            target: scene
            fuse: 1
            expand: 1
            pillFade: 0
            reveal: 1
          }
        }

        transitions: [
          Transition {
            to: "open"
            NumberAnimation { target: scene; property: "pillFade"; duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: scene; property: "fuse"; duration: 260; easing.type: Easing.OutCubic }
            SequentialAnimation {
              PauseAnimation { duration: 60 }
              NumberAnimation { target: scene; property: "expand"; duration: 460; easing.type: Easing.OutQuint }
            }
            SequentialAnimation {
              PauseAnimation { duration: 200 }
              NumberAnimation { target: scene; property: "reveal"; duration: 340; easing.type: Easing.OutCubic }
            }
          },
          Transition {
            to: ""
            NumberAnimation { target: scene; property: "reveal"; duration: 140; easing.type: Easing.OutCubic }
            SequentialAnimation {
              PauseAnimation { duration: 60 }
              NumberAnimation { target: scene; property: "expand"; duration: 360; easing.type: Easing.OutQuart }
            }
            SequentialAnimation {
              PauseAnimation { duration: 180 }
              ParallelAnimation {
                NumberAnimation { target: scene; property: "fuse"; duration: 260; easing.type: Easing.OutCubic }
                NumberAnimation { target: scene; property: "pillFade"; duration: 260; easing.type: Easing.InOutSine }
              }
            }
          }
        ]

        // Notifications, beside the bar while the panel is closed.
        ListView {
          id: popups
          readonly property bool here: Hyprland.focusedMonitor?.name === window.modelData.name

          anchors { top: parent.top; right: parent.right; rightMargin: 42 + 6 }
          width: window.notificationsWidth - 16
          height: visible ? contentHeight : 0
          visible: here && scene.pillFade > 0
          opacity: scene.pillFade
          interactive: false
          spacing: 6
          model: ScriptModel { values: Notifs.popups }

          delegate: Notice {
            width: ListView.view.width
            radius: 14
            onHoveredChanged: if (!hovered) Notifs.hold(modelData)
            Timer {
              interval: 1000; repeat: true
              running: parent.hovered
              triggeredOnStart: true
              onTriggered: Notifs.hold(modelData)
            }
          }

          add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { property: "x"; from: 42; to: 0; duration: 460; easing.type: Easing.OutQuint }
          }
          remove: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: 140; easing.type: Easing.OutCubic }
          }
          displaced: Transition {
            NumberAnimation { properties: "x,y"; duration: 260; easing.type: Easing.OutCubic }
            NumberAnimation { property: "opacity"; to: 1; duration: 180 }
          }
        }

        // Keeps the panel open while the mouse is anywhere in here.
        Item {
          id: backdrop
          anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
          width: scene.expand > 0 ? 42 + (scene.width - 42) * scene.expand : 0
        }

        NotificationsColumn {
          x: 8
          y: 8
          width: window.notificationsWidth - 16
          height: parent.height - 16
          reveal: scene.reveal
        }

        // The pills grow with this item, so together they become the panel.
        Item {
          id: bar
          anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
          width: 42 + (window.panelWidth - 42) * scene.expand
          clip: true

          // seamless once the pills have met
          Rectangle {
            anchors.fill: parent
            visible: scene.fuse === 1
            radius: 14
            color: Theme.colors.bg
          }


          Pill {
            id: controlPillTop
            anchors.top: parent.top
            height: 42
            bottomLeftRadius: scene.innerRadius
            bottomRightRadius: scene.innerRadius

            PillContent {
              opacity: scene.pillFade

              HoverHandler {
                onHoveredChanged: {
                  if (hovered) {
                    closeTimer.stop()
                    window.open = true
                  }
                }
              }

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
                    color: Tools.recording ? Theme.colors.error
                         : window.open ? Theme.colors.primary : Theme.colors.outlineSoft
                  }
                }
              }
            }
          }

          Pill {
            id: statsPill
            anchors {
              top: controlPillTop.bottom
              topMargin: scene.gap
            }
            height: stats.implicitHeight + 20
            radius: scene.innerRadius

            PillContent {
              opacity: scene.pillFade

              Stats {
                id: stats
                anchors.centerIn: parent
              }
            }
          }

          Pill {
            anchors {
              top: statsPill.bottom
              topMargin: scene.gap
              bottom: clockPill.top
              bottomMargin: scene.gap
            }
            radius: scene.innerRadius

            PillContent {
              opacity: scene.pillFade
              enabled: !window.open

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

                onDoubleClicked: {
                  closeTimer.stop()
                  window.open = true
                }
              }
            }
          }

          Pill {
            id: clockPill
            anchors.bottom: controlPill.top
            anchors.bottomMargin: scene.gap
            height: time.implicitHeight + 24
            radius: scene.innerRadius

            PillContent {
              opacity: scene.pillFade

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
            topLeftRadius: scene.innerRadius
            topRightRadius: scene.innerRadius

            PillContent {
              opacity: scene.pillFade

              HoverHandler {
                onHoveredChanged: {
                  if (hovered) {
                    closeTimer.stop()
                    window.open = true
                  }
                }
              }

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
                    color: Tools.recording ? Theme.colors.error
                         : window.open ? Theme.colors.primary : Theme.colors.outlineSoft
                  }
                }
              }
            }
          }

          ControlTiles {
            id: control
            anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
            width: window.panelWidth
            reveal: scene.reveal
            open: window.open
            now: clock.date
            cpu: stats.cpu
            ram: stats.ram
            bat: stats.bat
          }
        }
      }
    }
  }
}
