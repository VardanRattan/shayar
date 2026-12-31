pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Shayar.Config
import Shayar.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils

ColumnLayout {
    id: root

    required property PopoutState popouts

    width: Tokens.sizes.bar.networkWidth
    spacing: Tokens.spacing.small

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: adapter?.enabled ? Bluetooth.devices.values.filter(d => d.adapter === adapter) : []
    property var discoveryOwner: null
    property string errorText
    readonly property int connectedCount: root.devices.reduce((total, d) => total + d.connected, 0)

    Component.onDestruction: {
        if (discoveryOwner && discoveryOwner.discovering)
            discoveryOwner.discovering = false;
    }

    StyledText {
        Layout.fillWidth: true
        visible: !!root.errorText
        text: root.errorText
        color: Colours.palette.m3error
        wrapMode: Text.WordWrap
    }
    PanelHeading {
        Layout.fillWidth: true
        title: Tr.tr("Bluetooth")
        icon: "bluetooth"
    }

    StyledText {
        visible: root.devices.length > 0
        Layout.topMargin: Tokens.spacing.small
        Layout.rightMargin: Tokens.padding.extraSmall
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: {
            const devices = root.devices;
            if (root.connectedCount > 0)
                // TRANSLATORS: %n = total paired devices, %1 = how many of them are connected
                return Tr.trN("%n device available (%1 connected)", "%n devices available (%1 connected)", devices.length).arg(root.connectedCount);
            return Tr.trN("%n device available", "%n devices available", devices.length);
        }
        color: root.connectedCount > 0
            ? PanelTokens.color("focus", Colours.palette, Colours.tPalette)
            : Colours.palette.m3onSurfaceVariant
        font: Tokens.font.title.small
    }

    StyledText {
        visible: root.devices.length === 0
        Layout.fillWidth: true
        text: !Bluetooth.defaultAdapter
            ? Tr.tr("No Bluetooth adapter found")
            : !Bluetooth.defaultAdapter.enabled
                ? Tr.tr("Bluetooth is turned off")
                : Bluetooth.defaultAdapter.discovering
                    ? Tr.tr("Searching for devices…")
                    : Tr.tr("No Bluetooth devices found")
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.body.small
        wrapMode: Text.WordWrap
    }

    Toggle {
        enabled: !!Bluetooth.defaultAdapter
        label: Tr.trCtx("Enabled", "toggle label")
        checked: Bluetooth.defaultAdapter?.enabled ?? false
        toggle.onToggled: {
            const adapter = Bluetooth.defaultAdapter;
            if (adapter)
                adapter.enabled = checked;
        }
    }

    Toggle {
        enabled: !!root.adapter?.enabled
        label: Tr.trCtx("Discovering", "bluetooth adapter state")
        checked: Bluetooth.defaultAdapter?.discovering ?? false
        toggle.onToggled: {
            const adapter = Bluetooth.defaultAdapter;
            if (adapter && adapter.enabled) {
                if (checked && !adapter.discovering)
                    root.discoveryOwner = adapter;
                adapter.discovering = checked;
                if (!checked)
                    root.discoveryOwner = null;
            }
        }
    }

    StyledRect {
        Layout.fillWidth: true
        Layout.topMargin: Tokens.spacing.extraSmall
        Layout.bottomMargin: Tokens.spacing.extraSmall
        implicitHeight: 1
        color: PanelTokens.color("hairline", Colours.palette, Colours.tPalette)
    }

    Repeater {
        model: ScriptModel {
            // Connected/paired devices first, then devices that report their own name, and unnamed ones last
            values: [...root.devices].sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || (!a.deviceName - !b.deviceName) || (a.name || a.address).localeCompare(b.name || b.address)).slice(0, 5)
        }

        RowLayout {
            id: device

            required property BluetoothDevice modelData
            property bool desiredConnected: false
            property bool connectAfterPair: false
            Timer {
                id: operationTimeout
                interval: 30000
                onTriggered: {
                    device.connectAfterPair = false;
                    if (device.modelData.connected !== device.desiredConnected)
                        root.errorText = Tr.tr("Device did not change connection state. Open Bluetooth settings for details.");
                }
            }
            property bool confirmForget: false
            readonly property bool loading: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting

            Connections {
                target: device.modelData
                function onConnectedChanged(): void {
                    if (device.modelData.connected === device.desiredConnected)
                        operationTimeout.stop();
                }
                function onPairedChanged(): void {
                    if (device.connectAfterPair && device.modelData.paired && root.adapter?.enabled) {
                        device.connectAfterPair = false;
                        device.modelData.connected = true;
                    }
                }
            }

            Layout.fillWidth: true
            Layout.rightMargin: Tokens.padding.extraSmall
            spacing: Tokens.spacing.small

            opacity: 0
            scale: 0.7

            Component.onCompleted: {
                opacity = 1;
                scale = 1;
            }

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }

            Behavior on scale {
                Anim {}
            }

            MaterialIcon {
                text: Icons.getBluetoothIcon(device.modelData.icon)
            }

            StyledText {
                id: deviceName
                Layout.leftMargin: Tokens.spacing.extraSmall
                Layout.rightMargin: Tokens.spacing.extraSmall
                Layout.fillWidth: true
                text: device.modelData.name || device.modelData.address
                elide: Text.ElideRight

                HoverHandler {
                    id: deviceNameHover
                }

                ToolTip.text: device.modelData.name || device.modelData.address
                ToolTip.visible: deviceNameHover.hovered
                ToolTip.delay: Tokens.anim.durations.small
            }

            MaterialIcon {
                visible: device.modelData.state === BluetoothDeviceState.Connected
                text: device.modelData.batteryAvailable ? Icons.getBatteryIcon(device.modelData.battery) : "bluetooth_connected"
                color: device.modelData.batteryAvailable && device.modelData.battery < 0.2
                    ? PanelTokens.color("destructive", Colours.palette, Colours.tPalette)
                    : Colours.palette.m3onSurfaceVariant
            }

            StyledRect {
                id: connectBtn

                implicitWidth: implicitHeight
                implicitHeight: connectIcon.implicitHeight + Tokens.padding.extraSmall

                radius: Tokens.rounding.full
                color: Qt.alpha(PanelTokens.color("focus", Colours.palette, Colours.tPalette), device.modelData.state === BluetoothDeviceState.Connected ? 1 : 0)

                CircularIndicator {
                    anchors.fill: parent
                    running: device.loading
                }

                PopoutAction {
                    color: device.modelData.state === BluetoothDeviceState.Connected ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                    disabled: device.loading || !root.adapter?.enabled
                    Accessible.name: device.modelData.connected ? Tr.tr("Disconnect device") : device.modelData.paired ? Tr.tr("Connect device") : Tr.tr("Pair device")
                    onClicked: {
                        device.confirmForget = false;
                        root.errorText = "";
                        device.desiredConnected = !device.modelData.connected;
                        operationTimeout.restart();
                        if (!device.modelData.paired) {
                            device.connectAfterPair = true;
                            device.modelData.pair();
                        } else {
                            device.modelData.connected = !device.modelData.connected;
                        }
                    }
                }

                MaterialIcon {
                    id: connectIcon

                    anchors.centerIn: parent
                    animate: true
                    text: device.modelData.connected ? "link_off" : "link"
                    color: device.modelData.state === BluetoothDeviceState.Connected ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface

                    opacity: device.loading ? 0 : 1

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                }
            }

            Timer {
                id: forgetConfirmation
                interval: 5000
                onTriggered: device.confirmForget = false
            }
            Loader {
                visible: status === Loader.Ready
                asynchronous: true
                active: device.modelData.paired
                sourceComponent: Item {
                    implicitWidth: connectBtn.implicitWidth
                    implicitHeight: connectBtn.implicitHeight

                    PopoutAction {
                        radius: Tokens.rounding.full
                        disabled: device.loading
                        Accessible.name: device.confirmForget ? Tr.tr("Confirm forget device") : Tr.tr("Forget device")
                        onClicked: {
                            if (device.confirmForget)
                                device.modelData.forget();
                            else {
                                device.confirmForget = true;
                                forgetConfirmation.restart();
                            }
                        }
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: device.confirmForget ? "check" : "delete"
                    }
                }
            }
        }
    }

    IconTextButton {
        Layout.fillWidth: true
        Layout.topMargin: Tokens.spacing.medium
        inactiveColour: Colours.palette.m3primaryContainer
        inactiveOnColour: Colours.palette.m3onPrimaryContainer
        verticalPadding: Tokens.padding.extraSmall
        text: root.devices.length > 5 ? Tr.tr("All devices and settings") : Tr.tr("Open settings")
        icon: "settings"

        onClicked: root.popouts.detachRequested("bluetooth")
    }

    component Toggle: RowLayout {
        required property string label
        property alias checked: toggle.checked
        property alias toggle: toggle

        Layout.fillWidth: true
        Layout.rightMargin: Tokens.padding.extraSmall
        spacing: Tokens.spacing.medium

        StyledText {
            Layout.fillWidth: true
            text: parent.label
        }

        StyledSwitch {
            id: toggle
        }
    }
}
