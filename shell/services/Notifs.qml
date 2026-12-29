pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import Shayar
import Shayar.Config
import Shayar.I18n
import Shayar.State
import Shayar.Services
import qs.components.misc
import qs.services
import qs.utils

Singleton {
    id: root

    property list<NotifData> list: []
    readonly property list<NotifData> notClosed: list.filter(n => !n.closed)
    readonly property list<NotifData> popups: list.filter(n => n.popup)
    readonly property var groups: groupNotifications(list)

    // Build once per notification change, shared by the sidebar and lock screen.
    function groupNotifications(items: var): var {
        const groups = new Map();
        for (const notification of items) {
            let group = groups.get(notification.appName);
            if (!group) {
                group = {all: [], active: [], image: "", appIcon: "", urgency: NotificationUrgency.Low};
                groups.set(notification.appName, group);
            }
            group.all.push(notification);
            if (notification.closed)
                continue;
            group.active.push(notification);
            if (!group.image && notification.image)
                group.image = notification.image;
            if (!group.appIcon && notification.appIcon)
                group.appIcon = notification.appIcon;
            if (notification.urgency === NotificationUrgency.Critical
                    || (notification.urgency === NotificationUrgency.Normal && group.urgency !== NotificationUrgency.Critical))
                group.urgency = notification.urgency;
        }
        return groups;
    }

    // Update notification labels together
    // when a surface displaying notification ages is open.
    property double ageReference: Date.now()
    readonly property Timer ageClock: Timer {
        running: root.list.length > 0 && (root.popups.length > 0 || ShellState.anySidebarOpen() || (SessionManager.locked && !Config.lock.hideNotifs))
        triggeredOnStart: true
        repeat: true
        interval: 30000
        onTriggered: root.ageReference = Date.now()
    }

    function hasFullscreen(): bool {
        for (const monitor of Hypr.monitors.values) {
            if (monitor?.activeWorkspace?.toplevels.values.some(t => t.lastIpcObject.fullscreen > 1))
                return true;
        }
        return false;
    }

    function shouldShowPopup(): bool {
        if (PersistentState.doNotDisturb || ShellState.anySidebarOpen() || SessionManager.locked)
            return false;
        if (GlobalConfig.notifs.fullscreen === NotifsFullscreen.Off && hasFullscreen())
            return false;
        return true;
    }

    Connections {
        function onLockedChanged(): void {
            if (SessionManager.locked)
                root.popups.forEach(n => n.popup = false);
        }

        target: SessionManager
    }

    Connections {
        function onDoNotDisturbChanged(): void {
            if (!GlobalConfig.utilities.toasts.dndChanged)
                return;

            if (PersistentState.doNotDisturb)
                Toaster.toast(Tr.tr("Do not disturb enabled"), Tr.tr("Popup notifications are now disabled"), "do_not_disturb_on");
            else
                Toaster.toast(Tr.tr("Do not disturb disabled"), Tr.tr("Popup notifications are now enabled"), "do_not_disturb_off");
        }

        target: PersistentState
    }

    NotificationServer {
        id: server

        keepOnReload: false
        actionsSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: notif => {
            notif.tracked = true;

            const comp = notifComp.createObject(root, {
                popup: root.shouldShowPopup(),
                notification: notif
            });
            root.list = [comp, ...root.list];
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "clearNotifs"
        description: "Clear all notifications"
        onPressed: {
            for (const notif of root.list.slice())
                notif.close();
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "toggleDnd"
        description: "Toggle do not disturb"
        onPressed: {
            PersistentState.doNotDisturb = !PersistentState.doNotDisturb;
        }
    }

    IpcHandler {
        function count(): int {
            return root.notClosed.length;
        }

        function clear(): void {
            for (const notif of root.list.slice())
                notif.close();
        }

        function isDndEnabled(): bool {
            return PersistentState.doNotDisturb;
        }

        function toggleDnd(): void {
            PersistentState.doNotDisturb = !PersistentState.doNotDisturb;
        }

        function enableDnd(): void {
            PersistentState.doNotDisturb = true;
        }

        function disableDnd(): void {
            PersistentState.doNotDisturb = false;
        }

        target: "notifs"
    }

    Component {
        id: notifComp

        NotifData {}
    }
}
