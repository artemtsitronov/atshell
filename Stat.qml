import QtQuick

Column {
  id: stat
  property string label
  property int value

  Text {
    anchors.horizontalCenter: parent.horizontalCenter
    text: stat.label
    color: Theme.colors.fgMuted
    font { family: Theme.fontFamily; pixelSize: 10 }
  }
  Text {
    anchors.horizontalCenter: parent.horizontalCenter
    text: stat.value
    color: stat.value > 85 && stat.label !== "bat" ? Theme.colors.error : Theme.colors.fg
    font { family: Theme.fontFamily; pixelSize: 20; weight: Font.DemiBold }
  }
}
