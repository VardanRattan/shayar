pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: root

    readonly property alias running: props.running
    readonly property alias paused: props.paused
    readonly property alias elapsed: props.elapsed
    property int refCount: 0

    function start(extraArgs = []): void {
        if (!props.running && !commandProc.running)
            commandProc.exec(["shayar-record", "start", ...extraArgs]);
    }

    function stop(): void {
        if (props.running && !commandProc.running)
            commandProc.exec(["shayar-record", "stop"]);
    }

    function togglePause(): void {
        if (props.running && !commandProc.running)
            commandProc.exec(["shayar-record", props.paused ? "resume" : "pause"]);
    }

    PersistentProperties {
        id: props

        property bool running: false
        property bool paused: false
        property real elapsed: 0

        reloadableId: "recorder"
    }

    // Only the recorder listening on this display's private socket belongs to us.
    Process {
        id: checkProc

        command: ["shayar-record", "status"]
        onExited: code => {
            if (commandProc.running)
                return;
            if (props.running !== (code === 0)) {
                props.running = code === 0;
                props.paused = false;
                props.elapsed = 0;
            }
        }
    }

    Process {
        id: commandProc

        onExited: code => {
            const action = command[1];
            if (code === 0) {
                if (action === "start" || action === "stop") {
                    props.running = action === "start";
                    props.elapsed = 0;
                }
                props.paused = action === "pause";
            } else {
                checkProc.running = true;
            }
        }
    }

    // Reconcile after a shell restart and when opening the controls. Idle
    // controls do not need a process lookup every second.
    onRefCountChanged: {
        if (refCount === 1 && !commandProc.running)
            checkProc.running = true;
    }

    Timer {
        interval: 1000
        running: root.refCount > 0 && props.running && !commandProc.running
        repeat: true
        onTriggered: checkProc.running = true
    }

    Connections {
        function onSecondsChanged(): void {
            props.elapsed++;
        }

        enabled: props.running && !props.paused
        target: Time
    }
}
