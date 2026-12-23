import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: osd

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: Levels.shown || pill.reveal > 0
    anchors.bottom: true
    margins.bottom: 40
    implicitWidth: 372
    implicitHeight: 56
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}                 // never in the way of the mouse
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell:osd"

    OsdPill {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
    }
}
