import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// wallr draws the wallpaper and animates the changes, see ~/.local/bin/setwall.
// Starts it when it is not running, and draws the wallpaper itself without it.
Scope {
  id: root
  property bool wallr: true

  // Runs for as long as wallr does. If wallr is gone, this starts it again.
  Process {
    id: keeper
    running: true
    command: ["sh", "-c", `command -v wallr >/dev/null || exit 1
      if ! wallr ipc status >/dev/null 2>&1; then
        # the first picture after a start does not always show up, so look
        for i in 1 2 3 4 5; do
          setsid -w timeout 5 wallr set --no-theme -e fade -d 300ms "$(jq -r .wallpaper "$1")" >/dev/null 2>&1 </dev/null
          for j in 1 2 3 4 5 6 7 8 9 10; do
            hyprctl layers | grep -q "namespace: wallr" && break 2
            sleep 0.2
          done
        done
      fi
      pid=$(pgrep -u "$(id -u)" -of "^([^ ]*/)?wallr[- ]daemon") || exit 1
      echo up
      exec tail --pid="$pid" -f /dev/null`, "sh", Quickshell.shellPath("colors.json")]
    stdout: SplitParser { onRead: root.wallr = true }
    onExited: code => { if (code !== 0) root.wallr = false; again.restart(); }
  }
  Timer { id: again; interval: root.wallr ? 500 : 30000; onTriggered: keeper.running = true }

  Variants {
    model: root.wallr ? [] : Quickshell.screens

    PanelWindow {
      required property var modelData
      screen: modelData

      WlrLayershell.layer: WlrLayer.Background
      exclusionMode: ExclusionMode.Ignore
      anchors { top: true; bottom: true; left: true; right: true }

      Image {
        anchors.fill: parent
        source: Theme.wallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        retainWhileLoading: true
      }
    }
  }
}
