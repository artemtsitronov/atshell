import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

// Frosted glass over the whole screen: full blur behind the control center,
// fading out towards the left edge.
Item {
    id: frost

    required property var screen
    property bool open: false
    property real solid: 0          // width on the right with the full blur

    // tuning
    property real strength: 26      // blur at the right edge
    property real tint: 0        // how much of the background colour is in the glass

    property bool live: true        // follow the windows, or keep a still
    property bool ready: false      // the windows below have been copied
    property int rounding: 0        // hyprland's window corners
    property real amount: open && ready && !settle.running ? 1 : 0
    Behavior on amount {
        NumberAnimation { duration: frost.open ? (settle.running ? 160 : 460) : 360; easing.type: Easing.OutCubic }
    }

    onOpenChanged: {
        if (!open) return;
        roundingStatus.running = true;
        if (!settle.running) refresh();
    }
    onAmountChanged: if (amount === 0 && !open) ready = false

    function refresh() {
        Hyprland.refreshMonitors();
        Hyprland.refreshToplevels();
        patience.restart();
    }

    // Windows of this screen, bottom to top.
    readonly property var windows: {
        const monitor = Hyprland.monitors.values.find(m => m.name === screen.name);
        if (!monitor) return [];
        const shown = [monitor.activeWorkspace?.id, monitor.lastIpcObject.specialWorkspace?.id || undefined];
        const list = Hyprland.toplevels.values.filter(w => {
            const ipc = w.lastIpcObject;
            return w.wayland && ipc.at && !ipc.hidden
                && (shown.includes(ipc.workspace.id) || (ipc.pinned && ipc.monitor === monitor.id));
        });
        const level = w => (w.lastIpcObject.workspace.id < 0 ? 4 : 0)
            + (w.lastIpcObject.fullscreen ? 2 : 0) + (w.lastIpcObject.floating ? 1 : 0);
        return list.sort((a, b) => level(a) - level(b)
            || b.lastIpcObject.focusHistoryID - a.lastIpcObject.focusHistoryID);
    }

    // When the windows change it clears, waits for them to settle, and frosts again.
    Timer {
        id: settle
        interval: 450
        onTriggered: if (frost.open) frost.refresh()
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["workspacev2", "activespecial", "openwindow", "closewindow", "movewindowv2", "fullscreen", "changefloatingmode"].includes(event.name))
                settle.restart();
        }
    }

    // enough for the first frame of every window
    Timer {
        id: patience
        interval: 80
        onTriggered: if (wall.status === Image.Loading) restart(); else frost.ready = true
    }

    Process {
        id: roundingStatus
        command: ["hyprctl", "getoption", "decoration:rounding", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { frost.rounding = JSON.parse(text).int ?? 0; } catch (e) {}
            }
        }
    }

    // Keeps the wallpaper loaded, so the copy below has it from the first frame.
    Image {
        id: wall
        visible: false
        source: Theme.wallpaper
        sourceSize: Qt.size(frost.screen.width, frost.screen.height)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        retainWhileLoading: true
    }

    Loader {
        anchors.fill: parent
        active: frost.open || frost.amount > 0      // costs nothing while closed

        sourceComponent: Item {
            // The glass can not look at the screen, it would see itself.
            // So this rebuilds what is below it from the wallpaper and live windows.
            Item {
                id: below
                anchors.fill: parent

                Image {
                    anchors.fill: parent
                    source: Theme.wallpaper
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    retainWhileLoading: true
                    sourceSize: wall.sourceSize
                }

                Repeater {
                    model: ScriptModel { values: frost.windows }

                    ClippingRectangle {
                        required property var modelData
                        readonly property var ipc: modelData.lastIpcObject

                        x: ipc.at[0] - frost.screen.x
                        y: ipc.at[1] - frost.screen.y
                        width: ipc.size[0]
                        height: ipc.size[1]
                        radius: ipc.fullscreen === 2 ? 0 : frost.rounding
                        color: "transparent"

                        ScreencopyView {
                            anchors.fill: parent
                            captureSource: modelData.wayland
                            live: frost.live
                        }
                    }
                }
            }

            ShaderEffectSource {
                id: still
                sourceItem: below
                hideSource: true
                mipmap: true
                visible: false
            }

            FrostPass {
                id: across
                visible: false
                source: still
                glass: frost
                direction: Qt.vector2d(1, 0)
            }

            FrostPass {
                visible: frost.amount > 0
                source: across
                glass: frost
                direction: Qt.vector2d(0, 1)
            }
        }
    }
}
