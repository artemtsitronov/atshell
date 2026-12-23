import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The launcher: tap SUPER. Results on the left, files in the middle, what is
// selected on the right.
PanelWindow {
    id: launcher

    property bool open: false
    property int pane: 0            // 0 results, 1 files, 2 actions
    property bool moved: false      // you chose the pane, so leave it alone
    readonly property var item: pane === 2 ? subject : list(pane).current
    property var subject: null      // what the right side is about

    readonly property int gap: 6

    function list(which) { return [results, files, actions][which]; }

    function toggle() {
        if (open) { close(); return; }
        const name = Hyprland.focusedMonitor?.name;
        screen = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
        Tools.closePanel();
        input.text = "";
        reset();
        Search.start();
        open = true;
        input.forceActiveFocus();
    }

    Connections {
        target: Tools
        function onSearch(text) {
            if (!launcher.open) launcher.toggle();
            input.text = text;
        }
    }

    function close() {
        open = false;
        Search.forgetClips();
    }

    function reset() {
        pane = 0;
        moved = false;
        for (const which of [0, 1, 2]) { list(which).index = 0; list(which).armed = -1; }
    }

    function step(by) {
        const l = list(pane);
        if (l.items.length > 0) l.index = (l.index + by + l.items.length) % l.items.length;
        l.armed = -1;
        if (pane !== 2) moved = true;
    }

    function turn(by) {
        for (let next = pane + by; next >= 0 && next <= 2; next += by) {
            if (list(next).items.length === 0) continue;
            if (next === 2) actions.index = 0;
            pane = next;
            moved = true;
            return;
        }
    }

    function run(which, index) {
        const l = list(which);
        const item = l.items[index];
        if (!item) return;
        if (item.confirm && l.armed !== index) { l.armed = index; return; }
        const owner = which === 2 ? subject : item;
        close();
        Search.remember(owner?.key);
        item.run();
    }

    // files answer a moment later, and win when no app fits
    function settle() {
        if (!moved) pane = results.items.length === 0 || (results.items[0].kind === "web"
            && results.items[0].detail !== "Open website" && files.items.length > 0 && Search.query[0] !== "?") ? 1 : 0;
        if (pane === 1 && files.items.length === 0) pane = 0;
    }

    Connections {
        target: Search
        function onQueryChanged() { launcher.reset(); launcher.settle(); }
        function onFilesChanged() { launcher.settle(); }
        function onResultsChanged() { launcher.settle(); }
    }

    onItemChanged: {
        if (pane === 2) return;
        subject = item;
        Search.look(item?.path ?? "");
    }

    visible: open || body.opacity > 0 || frost.amount > 0
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "quickshell:launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region { width: launcher.open ? launcher.width : 0; height: launcher.open ? launcher.height : 0 }

    GlobalShortcut {
        name: "launcher"
        description: "Toggle the launcher"
        // a tap is bound to the release of SUPER, which may arrive as either
        property real last: 0
        function tap() {
            if (Date.now() - last < 60) return;
            last = Date.now();
            launcher.toggle();
        }
        onPressed: tap()
        onReleased: tap()
    }

    Frost {
        id: frost
        anchors.fill: parent
        screen: launcher.screen
        open: launcher.open
        solid: width                // the same everywhere
        strength: 18
        live: false                 // a still is enough here, and leaves more time for typing
    }

    MouseArea {
        anchors.fill: parent
        onClicked: launcher.close()
    }

    Item {
        id: body
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(40, (parent.height - height) * 0.4)
        width: Math.min(1120, parent.width - 80)
        height: bar.height + launcher.gap + results.height
        opacity: launcher.open ? 1 : 0
        scale: launcher.open ? 1 : 0.985
        Behavior on opacity { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }

        MouseArea { anchors.fill: parent }

        Rectangle {
            id: bar
            width: parent.width
            height: 56
            radius: 6
            topLeftRadius: 14
            topRightRadius: 14
            color: Theme.colors.bg

            Icon {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                name: ({ ">": "terminal", ";": "content_paste", "=": "calculate", "?": "language" })[input.text[0]] ?? "search"
            }

            Text {
                x: 56
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: "Search everything"
                color: Theme.colors.outlineSoft
                font { family: Theme.fontFamily; pixelSize: 20 }
            }

            TextInput {
                id: input
                x: 56
                width: parent.width - x - hints.width - 32
                anchors.verticalCenter: parent.verticalCenter
                clip: true
                focus: true
                color: Theme.colors.fg
                selectionColor: Theme.colors.primary
                selectedTextColor: Theme.colors.primaryText
                font { family: Theme.fontFamily; pixelSize: 20; weight: Font.DemiBold }
                onTextChanged: Search.query = text

                Keys.onPressed: event => {
                    const ctrl = event.modifiers & Qt.ControlModifier;
                    const shift = event.modifiers & Qt.ShiftModifier;
                    event.accepted = true;
                    if (event.key === Qt.Key_Escape) launcher.close();
                    else if (event.key === Qt.Key_Down || ctrl && event.key === Qt.Key_J) launcher.step(1);
                    else if (event.key === Qt.Key_Up || ctrl && event.key === Qt.Key_K) launcher.step(-1);
                    else if (event.key === Qt.Key_Backtab) launcher.turn(-1);
                    else if (event.key === Qt.Key_Tab) launcher.turn(1);
                    else if (event.key === Qt.Key_Right && cursorPosition === text.length) launcher.turn(1);
                    else if (event.key === Qt.Key_Left && launcher.pane > 0) launcher.turn(-1);
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        const text = input.text.trim();
                        if (shift && text !== "") { launcher.close(); Search.online(text).run(); }
                        else launcher.run(launcher.pane, launcher.list(launcher.pane).index);
                    }
                    else event.accepted = false;
                }
            }

            Text {
                id: hints
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                text: "> run   ; clipboard   ? web"
                color: Theme.colors.outlineSoft
                font { family: Theme.fontFamily; pixelSize: 12 }
            }
        }

        LauncherPane {
            id: results
            anchors.top: bar.bottom
            anchors.topMargin: launcher.gap
            width: (parent.width - 2 * launcher.gap) * 0.33
            height: rowsY + cell * count + 10
            bottomLeftRadius: 14
            label: Search.query[0] === ";" ? "clipboard" : "apps"
            items: Search.results
            active: launcher.pane === 0
            onSelected: index => { launcher.pane = 0; launcher.moved = true; results.index = index; }
            onPicked: index => { results.index = index; launcher.run(0, index); }
        }

        LauncherPane {
            id: files
            anchors.top: results.top
            anchors.left: results.right
            anchors.leftMargin: launcher.gap
            width: results.width
            height: results.height
            label: Search.query === "" ? "recent files" : "files"
            note: Search.indexed > 0 ? Search.indexed.toLocaleString(Qt.locale(), "f", 0) : ""
            items: Search.files
            active: launcher.pane === 1
            clickSelects: true
            onSelected: index => { launcher.pane = 1; launcher.moved = true; files.index = index; }
            onPicked: index => { files.index = index; launcher.run(1, index); }
        }

        LauncherPane {
            id: actions
            anchors.top: results.top
            anchors.left: files.right
            anchors.leftMargin: launcher.gap
            anchors.right: parent.right
            height: results.height
            bottomRightRadius: 14
            label: "preview"
            count: 5
            rowsY: height - items.length * cell - 10
            items: (launcher.subject?.actions ?? []).slice(0, 5)
            active: launcher.pane === 2
            onSelected: index => launcher.run(2, index)
            onPicked: index => launcher.run(2, index)

            LauncherPreview {
                x: 16
                y: 34
                width: parent.width - 32
                height: actions.rowsY - y - 8
                item: launcher.subject
            }
        }
    }
}
