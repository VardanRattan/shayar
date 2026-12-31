pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Shayar
import Shayar.I18n
import qs.components
import qs.components.effects
import qs.services

MouseArea {
    id: root

    required property LazyLoader loader
    required property ShellScreen screen

    signal captured(string path)
    property bool onClient

    property real realBorderWidth: onClient ? (Hypr.options["general:border_size"] ?? 1) : 2
    property real realRounding: onClient ? (Hypr.options["decoration:rounding"] ?? 0) : 0

    property real ssx
    property real ssy

    property real sx: 0
    property real sy: 0
    property real ex: screen.width
    property real ey: screen.height

    property real rsx: Math.min(sx, ex)
    property real rsy: Math.min(sy, ey)
    property real sw: Math.abs(sx - ex)
    property real sh: Math.abs(sy - ey)

    function adjustSelection(dx: real, dy: real, resize: bool): void {
        onClient = false;
        if (resize) {
            ex = Math.max(0, Math.min(screen.width, ex + dx));
            ey = Math.max(0, Math.min(screen.height, ey + dy));
        } else {
            const left = Math.min(sx, ex);
            const top = Math.min(sy, ey);
            const right = Math.max(sx, ex);
            const bottom = Math.max(sy, ey);
            const moveX = Math.max(-left, Math.min(screen.width - right, dx));
            const moveY = Math.max(-top, Math.min(screen.height - bottom, dy));
            sx += moveX;
            ex += moveX;
            sy += moveY;
            ey += moveY;
        }
    }

    property list<var> clients: {
        const mon = Hypr.monitorFor(screen);
        if (!mon)
            return [];

        const wsAddress = Hypr.specialWorkspaceFor(mon)?.address ?? mon.activeWorkspace?.address;
        if (!wsAddress)
            return [];

        return Hypr.toplevelsForWs(wsAddress).sort((a, b) => {
            // Pinned first, then fullscreen, then floating, then any other
            const ac = a?.lastIpcObject;
            const bc = b?.lastIpcObject;
            if (!ac || !bc)
                return !ac - !bc; // Missing IPC last
            return (bc.pinned - ac.pinned) || ((bc.fullscreen !== 0) - (ac.fullscreen !== 0)) || (bc.floating - ac.floating);
        });
    }

    function checkClientRects(x: real, y: real): void {
        for (const client of clients) {
            if (!client)
                continue;

            const ipc = client.lastIpcObject;
            if (!ipc?.at || !ipc?.size)
                continue;

            let {
                at: [cx, cy],
                size: [cw, ch]
            } = ipc;
            cx -= screen.x;
            cy -= screen.y;
            if (cx <= x && cy <= y && cx + cw >= x && cy + ch >= y) {
                onClient = true;
                sx = Math.max(0, Math.min(screen.width, cx));
                sy = Math.max(0, Math.min(screen.height, cy));
                ex = Math.max(0, Math.min(screen.width, cx + cw));
                ey = Math.max(0, Math.min(screen.height, cy + ch));
                break;
            }
        }
    }

    function save(): void {
        const x = Math.max(0, Math.floor(rsx));
        const y = Math.max(0, Math.floor(rsy));
        const right = Math.min(Math.ceil(screen.width), Math.ceil(rsx + sw));
        const bottom = Math.min(Math.ceil(screen.height), Math.ceil(rsy + sh));
        if (right <= x || bottom <= y)
            return;

        const runtimeDir = Quickshell.env("XDG_RUNTIME_DIR");
        if (!runtimeDir) {
            Quickshell.execDetached(["notify-send", "-a", "Shayar", Tr.tr("Screenshot failed"), Tr.tr("Runtime directory is unavailable")]);
            return;
        }
        const tmpfile = Qt.resolvedUrl(`${runtimeDir}/shayar-picker-${Quickshell.processId}-${Date.now()}.png`);
        CUtils.saveItem(screencopy, tmpfile, Qt.rect(x, y, right - x, bottom - y), path => {
            if (root.loader.clipboardOnly) {
                Quickshell.execDetached(["sh", "-c", "if wl-copy --type image/png < \"$1\"; then notify-send -a Shayar 'Screenshot taken' 'Screenshot copied to clipboard'; else notify-send -a Shayar 'Screenshot failed' 'Could not copy the image to the clipboard'; fi; rm -f -- \"$1\"", "_", path]);
            } else {
                root.captured(path);
            }
            closeAnim.start();
        }, path => {
            Quickshell.execDetached(["rm", "-f", "--", path]);
            Quickshell.execDetached(["notify-send", "-a", "Shayar", Tr.tr("Screenshot failed"), Tr.tr("Could not save the selected area")]);
        });
    }

    onClientsChanged: checkClientRects(mouseX, mouseY)

    anchors.fill: parent
    opacity: 0
    hoverEnabled: true
    cursorShape: Qt.CrossCursor

    Component.onCompleted: {
        Hypr.extras.refreshOptions();

        // Break binding if frozen
        if (loader.freeze)
            clients = clients;

        opacity = 1;

        const ipc = clients[0]?.lastIpcObject;
        if (ipc?.at && ipc?.size) {
            const cx = ipc.at[0] - screen.x;
            const cy = ipc.at[1] - screen.y;
            onClient = true;
            sx = Math.max(0, Math.min(screen.width, cx));
            sy = Math.max(0, Math.min(screen.height, cy));
            ex = Math.max(0, Math.min(screen.width, cx + ipc.size[0]));
            ey = Math.max(0, Math.min(screen.height, cy + ipc.size[1]));
        } else {
            sx = screen.width / 2 - 100;
            sy = screen.height / 2 - 100;
            ex = screen.width / 2 + 100;
            ey = screen.height / 2 + 100;
        }
    }

    onPressed: event => {
        ssx = event.x;
        ssy = event.y;
    }

    onReleased: {
        if (closeAnim.running)
            return;

        if (root.loader.freeze) {
            save();
        } else {
            overlay.visible = border.visible = false;
            screencopy.visible = false;
            screencopy.active = true;
        }
    }

    onPositionChanged: event => {
        const x = event.x;
        const y = event.y;

        if (pressed) {
            onClient = false;
            sx = ssx;
            sy = ssy;
            ex = x;
            ey = y;
        } else {
            checkClientRects(x, y);
        }
    }

    focus: true
    Keys.onEscapePressed: closeAnim.start()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.save();
            event.accepted = true;
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
            const step = 10;
            const dx = event.key === Qt.Key_Left ? -step : event.key === Qt.Key_Right ? step : 0;
            const dy = event.key === Qt.Key_Up ? -step : event.key === Qt.Key_Down ? step : 0;
            root.adjustSelection(dx, dy, Boolean(event.modifiers & Qt.ShiftModifier));
            event.accepted = true;
        }
    }

    SequentialAnimation {
        id: closeAnim

        PropertyAction {
            target: root.loader
            property: "closing"
            value: true
        }
        ParallelAnimation {
            Anim {
                target: root
                property: "opacity"
                to: 0
                type: Anim.StandardLarge
            }
            Anim {
                target: root
                properties: "rsx,rsy"
                to: 0
            }
            Anim {
                target: root
                property: "sw"
                to: root.screen.width
            }
            Anim {
                target: root
                property: "sh"
                to: root.screen.height
            }
        }
        PropertyAction {
            target: root.loader
            property: "activeAsync"
            value: false
        }
    }

    Process {
        running: true
        command: ["hyprctl", "cursorpos", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const pos = JSON.parse(text);
                root.checkClientRects(pos.x - root.screen.x, pos.y - root.screen.y);
            }
        }
    }

    Loader {
        id: screencopy

        asynchronous: true
        anchors.fill: parent

        active: root.loader.freeze

        sourceComponent: ScreencopyView {
            captureSource: root.screen

            onHasContentChanged: {
                if (hasContent && !root.loader.freeze) {
                    overlay.visible = border.visible = true;
                    root.save();
                }
            }
        }
    }

    StyledRect {
        id: overlay

        anchors.fill: parent
        color: Colours.palette.m3secondaryContainer
        opacity: 0.3

        layer.enabled: true
        layer.effect: Mask {
            maskSource: selectionWrapper
            maskInverted: true
        }
    }

    Item {
        id: selectionWrapper

        anchors.fill: parent
        layer.enabled: true
        visible: false

        Rectangle {
            id: selectionRect

            radius: root.realRounding
            x: root.rsx
            y: root.rsy
            implicitWidth: root.sw
            implicitHeight: root.sh
        }
    }

    Rectangle {
        id: border

        color: "transparent"
        radius: root.realRounding > 0 ? root.realRounding + root.realBorderWidth : 0
        border.width: root.realBorderWidth
        border.color: Colours.palette.m3primary

        x: selectionRect.x - root.realBorderWidth
        y: selectionRect.y - root.realBorderWidth
        implicitWidth: selectionRect.implicitWidth + root.realBorderWidth * 2
        implicitHeight: selectionRect.implicitHeight + root.realBorderWidth * 2

        Behavior on border.color {
            CAnim {}
        }
    }

    StyledRect {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Tokens.padding.large
        anchors.horizontalCenter: parent.horizontalCenter
        z: 2
        enabled: false
        radius: Tokens.rounding.full
        color: Colours.palette.m3surfaceContainerHigh
        implicitWidth: Math.min(root.width - Tokens.padding.large * 2, hint.implicitWidth + Tokens.padding.large * 2)
        implicitHeight: hint.implicitHeight + Tokens.padding.small * 2

        StyledText {
            id: hint
            width: parent.width - Tokens.padding.large * 2
            anchors.centerIn: parent
            text: Tr.tr("Arrows move 10 px · Shift+arrows resize · Enter capture · Esc cancel")
            wrapMode: Text.Wrap
            color: Colours.palette.m3onSurface
            font: Tokens.font.body.small
        }
    }

    Behavior on opacity {
        Anim {
            type: Anim.StandardLarge
        }
    }

    Behavior on rsx {
        enabled: !root.pressed

        Anim {}
    }

    Behavior on rsy {
        enabled: !root.pressed

        Anim {}
    }

    Behavior on sw {
        enabled: !root.pressed

        Anim {}
    }

    Behavior on sh {
        enabled: !root.pressed

        Anim {}
    }
}
