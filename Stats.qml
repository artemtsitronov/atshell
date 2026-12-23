import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

Column {
  id: root
  spacing: 8

  property int cpu: 0
  property int ram: 0
  readonly property int bat: Math.round(UPower.displayDevice.percentage * 100)
  property real lastIdle: 0
  property real lastTotal: 0

  FileView {
    id: stat
    path: "/proc/stat"
    onLoaded: {
      const f = text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number)
      const idle = f[3] + f[4]
      const total = f.reduce((a, b) => a + b, 0)
      if (total > root.lastTotal)
        root.cpu = Math.round(100 * (1 - (idle - root.lastIdle) / (total - root.lastTotal)))
      root.lastIdle = idle
      root.lastTotal = total
    }
  }

  FileView {
    id: mem
    path: "/proc/meminfo"
    onLoaded: {
      const get = key => Number(text().match(new RegExp(key + ":\\s+(\\d+)"))[1])
      root.ram = Math.round(100 * (1 - get("MemAvailable") / get("MemTotal")))
    }
  }

  Timer {
    interval: 2000; running: true; repeat: true
    onTriggered: { stat.reload(); mem.reload() }
  }

  Stat { anchors.horizontalCenter: parent.horizontalCenter; label: "cpu"; value: root.cpu }
  Stat { anchors.horizontalCenter: parent.horizontalCenter; label: "ram"; value: root.ram }
  Stat { anchors.horizontalCenter: parent.horizontalCenter; label: "bat"; value: root.bat }
}
