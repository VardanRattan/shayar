pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Shayar.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root
    title: qsTr("Displays")

    property var outputs: []
    property string result
    property var rollback: []
    property bool reverting: false
    property bool confirming: false
    property int secondsRemaining: 15
    property int activeDisplayIndex
    property int activeFieldIndex
    readonly property var keyboardFields: root.outputs.length > 1
        ? [qsTr("Mode"), qsTr("Scale"), qsTr("Layout"), qsTr("Apply")]
        : [qsTr("Mode"), qsTr("Scale"), qsTr("Apply")]

    function adjustKeyboardField(direction: int): void {
        const display = displays.itemAt(activeDisplayIndex);
        if (!display)
            return;

        if (keyboardFields[activeFieldIndex] === qsTr("Mode") && display.availableModes.length) {
            const current = display.availableModes.indexOf(display.mode);
            const next = (current + direction + display.availableModes.length) % display.availableModes.length;
            display.mode = display.availableModes[next];
        } else if (keyboardFields[activeFieldIndex] === qsTr("Scale")) {
            display.scale = Math.max(1, Math.min(3, Math.round((display.scale + direction * 0.25) * 4) / 4));
        } else if (keyboardFields[activeFieldIndex] === qsTr("Layout") && display.mirrorChoices.length) {
            let current = display.mirrorChoices.findIndex(choice => choice.value === display.mirror);
            current = (current + direction + display.mirrorChoices.length) % display.mirrorChoices.length;
            display.mirror = display.mirrorChoices[current].value;
        }
    }

    function applyKeyboardSelection(): void {
        const display = displays.itemAt(activeDisplayIndex);
        if (display)
            apply(display.modelData, display.mode, display.scale, display.mirror);
    }

    function apply(output: var, mode: string, scale: real, mirror: string): void {
        if (change.running || rollback.length)
            return;
        if (!/^[a-zA-Z0-9_.-]+$/.test(output.name)) {
            result = qsTr("Invalid display selection; no changes were made");
            return;
        }
        if (mirror && (!/^[a-zA-Z0-9_.-]+$/.test(mirror) || mirror === output.name || !outputs.some(item => item.name === mirror))) {
            result = qsTr("Choose another connected display as the mirror target");
            return;
        }
        const modesList = output.availableModes?.length ? Array.from(output.availableModes) : [];
        if (!modesList.includes(mode) || !/^\d+x\d+@\d+(\.\d+)?Hz$/.test(mode)) {
            result = qsTr("Choose an available display mode");
            return;
        }
        if (!Number.isFinite(scale) || scale < 1 || scale > 3) {
            result = qsTr("Choose a scale between 1 and 3");
            return;
        }
        if (![output.width, output.height, output.refreshRate, output.scale, output.x, output.y].every(Number.isFinite)
            || output.width <= 0 || output.height <= 0) {
            result = qsTr("Could not read the current display settings");
            return;
        }
        const current = output.width + "x" + output.height + "@" + output.refreshRate;
        const position = output.x + "x" + output.y;
        const oldMirror = output.mirrorOf === "none" ? "" : output.mirrorOf ?? "";
        if (oldMirror && !/^[a-zA-Z0-9_.-]+$/.test(oldMirror)) {
            result = qsTr("Could not read the current display settings");
            return;
        }
        rollback = rule(output.name, current, output.scale, position, oldMirror);
        confirming = false;
        result = qsTr("Applying display changes…");
        change.exec(rule(output.name, mode.slice(0, -2), scale, mirror || oldMirror ? "auto-right" : position, mirror));
    }

    function rule(name: string, mode: string, scale: real, position: string, mirror: string): var {
        return ["hyprctl", "eval", `hl.monitor({output="${name}",mode="${mode}",scale=${scale},position="${position}",mirror="${mirror}"})`];
    }

    function revert(status: string): void {
        if (!rollback.length || change.running)
            return;
        countdown.stop();
        confirming = false;
        reverting = true;
        result = status;
        change.exec(rollback);
    }

    function handlePageKey(event: var): void {
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            const direction = event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) ? -1 : 1;
            activeFieldIndex = (activeFieldIndex + direction + keyboardFields.length) % keyboardFields.length;
        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
            if (outputs.length)
                activeDisplayIndex = (activeDisplayIndex + (event.key === Qt.Key_Up ? -1 : 1) + outputs.length) % outputs.length;
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
            adjustKeyboardField(event.key === Qt.Key_Left ? -1 : 1);
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            applyKeyboardSelection();
        } else if (event.key === Qt.Key_K && rollback.length && !change.running) {
            countdown.stop();
            confirming = false;
            rollback = [];
            result = qsTr("Display changes kept");
        } else if (event.key === Qt.Key_R && rollback.length && !change.running) {
            revert(qsTr("Restoring previous display settings…"));
        } else {
            return;
        }
        event.accepted = true;
    }

    Component.onDestruction: {
        if (rollback.length)
            Quickshell.execDetached(rollback);
    }

    onOutputsChanged: {
        if (!outputs.length)
            activeDisplayIndex = 0;
        else if (activeDisplayIndex >= outputs.length)
            activeDisplayIndex = outputs.length - 1;
        if (activeFieldIndex >= keyboardFields.length)
            activeFieldIndex = 0;
    }

    readonly property Process queryProcess: Process {
        id: query
        command: ["hyprctl", "-j", "monitors"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text);
                    if (Array.isArray(parsed))
                        root.outputs = parsed;
                    else
                        root.result = qsTr("Could not read connected displays");
                } catch (error) {
                    root.result = qsTr("Could not read connected displays");
                }
            }
        }
        onExited: code => {
            if (code !== 0)
                root.result = qsTr("Could not read connected displays");
        }
    }

    readonly property Process changeProcess: Process {
        id: change
        onExited: code => {
            if (root.reverting) {
                root.reverting = false;
                if (code === 0) {
                    root.rollback = [];
                    root.confirming = false;
                    root.result = qsTr("Previous display settings restored");
                } else {
                    root.result = qsTr("Could not restore previous settings. Try Revert again.");
                }
            } else if (code === 0) {
                if (root.rollback.length) {
                    root.confirming = true;
                    root.secondsRemaining = 15;
                    root.result = qsTr("Display change applied. Confirm within 15 seconds or it will revert.");
                    countdown.restart();
                }
            } else {
                const failure = qsTr("Display change failed; restoring previous settings…");
                root.result = failure;
                Qt.callLater(() => root.revert(failure));
            }
            query.running = true
        }
    }

    readonly property Timer revertTimer: Timer {
        id: countdown
        interval: 1000
        repeat: true
        onTriggered: {
            if (root.secondsRemaining > 1)
                root.secondsRemaining--;
            else
                root.revert(qsTr("Display confirmation expired; restoring previous settings…"));
        }
    }

    ColumnLayout {
        focus: true
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: event => root.handlePageKey(event)

        anchors.horizontalCenter: parent.horizontalCenter
        width: root.cappedWidth
        spacing: Tokens.spacing.medium

        RowLayout {
            visible: root.rollback.length > 0
            Layout.fillWidth: true

            TextButton {
                text: qsTr("Keep changes (K)")
                enabled: !change.running
                onClicked: {
                    countdown.stop();
                    root.rollback = [];
                    root.result = qsTr("Display changes kept");
                }
            }

            TextButton {
                text: qsTr("Revert now (R)")
                enabled: !change.running
                onClicked: root.revert(qsTr("Restoring previous display settings…"))
            }

            StyledText {
                text: root.reverting || change.running
                    ? root.reverting
                        ? root.result
                        : qsTr("Applying display changes…")
                    : root.confirming
                        ? qsTr("Reverts in %1 seconds unless kept").arg(root.secondsRemaining)
                        : qsTr("Use Revert now to retry or Keep changes to dismiss")
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: qsTr("%1 · Tab field · ↑/↓ display · ←/→ value · Enter apply")
                .arg(root.keyboardFields[root.activeFieldIndex])
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.mono.builders.small.scale(0.88).build()
            wrapMode: Text.WordWrap
        }

        StyledText {
            text: root.result
            visible: !!text
        }

        Repeater {
            id: displays
            model: root.outputs

            ColumnLayout {
                id: display
                required property var modelData
                required property int index
                property var availableModes: modelData.availableModes?.length ? Array.from(modelData.availableModes) : []
                property string mode: availableModes.find(m => {
                    const [size, rate] = m.split("@");
                    return size === modelData.width + "x" + modelData.height
                        && Math.abs(parseFloat(rate) - modelData.refreshRate) < 0.01;
                }) ?? ""
                property real scale: modelData.scale
                property string mirror: modelData.mirrorOf === "none" ? "" : modelData.mirrorOf ?? ""
                property var mirrorChoices: {
                    const choices = [{ text: qsTr("Extend"), value: "" }];
                    if (display.mirror && !root.outputs.some(output => output.name === display.mirror))
                        choices.push({ text: qsTr("Unavailable: %1").arg(display.mirror), value: display.mirror });
                    for (const output of root.outputs) {
                        if (output.name !== modelData.name)
                            choices.push({ text: qsTr("Mirror on %1").arg(output.name), value: output.name });
                    }
                    return choices;
                }

                Layout.fillWidth: true
                enabled: !root.rollback.length && !change.running

                SectionHeader {
                    text: display.index === root.activeDisplayIndex
                        ? qsTr("Selected: %1").arg(display.modelData.name)
                        : display.modelData.name
                }

                SelectRow {
                    label: qsTr("Mode")
                    menuItems: modes.instances
                    active: menuItems.find(item => item.text === display.mode) ?? null
                    onSelected: item => {
                        root.activeDisplayIndex = display.index;
                        root.activeFieldIndex = 0;
                        display.mode = item.text;
                    }

                    Variants {
                        id: modes
                        model: display.availableModes
                        MenuItem {
                            required property string modelData
                            text: modelData
                        }
                    }
                }

                StepperRow {
                    label: qsTr("Scale")
                    value: display.scale
                    from: 1
                    to: 3
                    stepSize: 0.25
                    onMoved: value => {
                        root.activeDisplayIndex = display.index;
                        root.activeFieldIndex = 1;
                        display.scale = value;
                    }
                }

                SelectRow {
                    visible: root.outputs.length > 1
                    label: qsTr("Layout")
                    menuItems: mirrorOptions.instances
                    active: menuItems.find(item => item.value === display.mirror)
                    onSelected: item => {
                        root.activeDisplayIndex = display.index;
                        root.activeFieldIndex = root.keyboardFields.indexOf(qsTr("Layout"));
                        display.mirror = item.value;
                    }

                    Variants {
                        id: mirrorOptions
                        model: display.mirrorChoices
                        MenuItem {
                            required property var modelData
                            text: modelData.text
                            value: modelData.value
                        }
                    }
                }

                RowButton {
                    icon: "check"
                    text: display.index === root.activeDisplayIndex ? qsTr("Apply (Enter)") : qsTr("Apply")
                    disabled: !display.mode
                    onClicked: {
                        root.activeDisplayIndex = display.index;
                        root.activeFieldIndex = root.keyboardFields.length - 1;
                        root.apply(display.modelData, display.mode, display.scale, display.mirror);
                    }
                }
            }
        }
    }
}
