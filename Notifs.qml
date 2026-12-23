pragma Singleton
import Quickshell
import Quickshell.Services.Notifications
import QtQuick

Singleton {
    id: notifs

    property bool muted: false
    property var popups: []         // still on screen, newest first
    property var until: ({})        // id -> when its popup goes away
    property var times: ({})        // id -> when it arrived
    readonly property var all: server.trackedNotifications.values.slice().reverse()

    function hide(notification) {
        popups = popups.filter(n => n !== notification);
    }

    function hold(notification) {
        if (until[notification.id] !== Infinity)
            until[notification.id] = Date.now() + 5000;
    }

    function open(notification) {
        const action = notification.actions.find(a => a.identifier === "default");
        if (action) action.invoke();
        else notification.dismiss();
    }

    function clear() {
        for (const notification of all) notification.dismiss();
    }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        imageSupported: true
        actionsSupported: true

        onNotification: notification => {
            const id = notification.id;
            notification.tracked = true;
            notification.closed.connect(() => notifs.hide(notification));
            if (notification.lastGeneration) return;

            notifs.times[id] = Qt.formatDateTime(new Date(), "HH:mm");
            const critical = notification.urgency === NotificationUrgency.Critical;
            if (notifs.muted && !critical) return;
            notifs.until[id] = critical ? Infinity : Date.now() + 5000;
            notifs.popups = [notification, ...notifs.popups.filter(n => n !== notification)].slice(0, 5);
        }
    }

    Timer {
        interval: 250
        repeat: true
        running: notifs.popups.length > 0
        onTriggered: {
            const now = Date.now();
            for (const notification of notifs.popups) {
                if (notifs.until[notification.id] > now) continue;
                if (notification.transient) notification.expire();
                else notifs.hide(notification);
            }
        }
    }
}
