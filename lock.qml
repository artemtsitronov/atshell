//@ pragma ShellId atshell-lock
import QtQuick
import Quickshell
import Quickshell.Services.Pam
import Quickshell.Wayland

// The lock screen, started by lock.sh.
ShellRoot {
    id: root

    property string password: ""
    property string trouble: ""     // what went wrong last time
    property bool checking: false
    property bool leaving: false
    signal cleared
    signal refused

    Component.onCompleted: Quickshell.watchFiles = false    // editing the shell must not disturb this

    function submit() {
        if (checking || leaving || password === "") return;
        trouble = "";
        checking = true;
        if (!pam.start()) refuse("Could not check the password");
    }

    function refuse(why) {
        checking = false;
        trouble = why;
        password = "";
        cleared();
        refused();
    }

    PamContext {
        id: pam
        config: "hyprlock"
        property string said: ""
        onPamMessage: {
            if (responseRequired) respond(root.password);
            else if (message !== "") said = message;     // like being locked out after too many tries
        }
        onCompleted: result => {
            if (result === PamResult.Success) {
                root.password = "";
                root.leaving = true;
                goodbye.start();
            } else root.refuse(said || "Wrong password");
            said = "";
        }
    }

    // let the pills leave first
    Timer {
        id: goodbye
        interval: 320
        onTriggered: { lock.locked = false; Qt.quit(); }
    }

    WlSessionLock {
        id: lock
        locked: true

        WlSessionLockSurface {
            id: surface
            color: Theme.colors.bg

            LockScreen {
                anchors.fill: parent
                auth: root
            }
        }
    }
}
