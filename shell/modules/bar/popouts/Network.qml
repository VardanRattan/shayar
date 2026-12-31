pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Shayar.Config
import Shayar.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils

ColumnLayout {
    id: root

    required property PopoutState popouts

    property string connectingToSsid: ""
    property int connectionRequest: 0
    property string errorText
    property string view: "wireless" // "wireless" or "ethernet"
    property var passwordNetwork: null
    property bool showPasswordDialog: false

    spacing: Tokens.spacing.small
    width: Tokens.sizes.bar.networkWidth

    Timer {
        id: connectionTimeout
        interval: 60000
        onTriggered: {
            root.connectingToSsid = "";
            root.errorText = Tr.tr("Connection is taking longer than expected. Open settings to check its status.");
        }
    }
    StyledText {
        Layout.fillWidth: true
        visible: !!root.errorText
        text: root.errorText
        color: Colours.palette.m3error
        wrapMode: Text.WordWrap
    }
    // Only show Wi-Fi / Ethernet switcher when an Ethernet cable is actually connected.
    readonly property bool ethernetConnected: Nmcli.ethernetDevices.some(d => d.connected)

    StyledRect {
        Layout.fillWidth: true
        visible: root.ethernetConnected
        implicitHeight: tabRow.implicitHeight + 6
        radius: 8
        color: Colours.palette.m3surfaceContainer
        border.width: 1
        border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.28)

        RowLayout {
            id: tabRow
            anchors.fill: parent
            anchors.margins: 3
            spacing: 4

            StyledRect {
                Layout.fillWidth: true
                implicitHeight: 28
                radius: 6
                color: root.view === "wireless" ? Colours.palette.m3primary : "transparent"

                StyledText {
                    anchors.centerIn: parent
                    text: Tr.tr("Wi-Fi")
                    font: Tokens.font.label.medium
                    color: root.view === "wireless" ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.view = "wireless"
                }
            }

            StyledRect {
                Layout.fillWidth: true
                implicitHeight: 28
                radius: 6
                color: root.view === "ethernet" ? Colours.palette.m3primary : "transparent"

                StyledText {
                    anchors.centerIn: parent
                    text: Tr.tr("Ethernet")
                    font: Tokens.font.label.medium
                    color: root.view === "ethernet" ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.view = "ethernet"
                }
            }
        }
    }
    // Wireless section
    PanelHeading {
        visible: root.view === "wireless"
        Layout.fillWidth: true
        title: Tr.tr("Wireless")
        icon: "wifi"
    }

    StyledText {
        visible: root.view === "wireless"
            && (!Nmcli.wifiEnabled || !!Nmcli.active || Nmcli.networks.length > 0)
        Layout.preferredHeight: visible ? implicitHeight : 0
        Layout.topMargin: visible ? Tokens.spacing.small : 0
        Layout.rightMargin: Tokens.padding.extraSmall
        Layout.fillWidth: true
        text: !Nmcli.wifiEnabled
            ? Tr.tr("Wi-Fi is turned off")
            : Nmcli.active
            ? Tr.tr("Connected to %1").arg(Nmcli.active.ssid)
            : Tr.trN("%n network available", "%n networks available", Nmcli.networks.length)
        color: Nmcli.wifiEnabled && Nmcli.active
            ? PanelTokens.color("focus", Colours.palette, Colours.tPalette)
            : Colours.palette.m3onSurfaceVariant
        font: Nmcli.wifiEnabled && Nmcli.active ? Tokens.font.title.small : Tokens.font.body.small
        elide: Text.ElideRight
        ToolTip.text: Nmcli.active?.ssid ?? ""
        ToolTip.visible: Nmcli.wifiEnabled && !!Nmcli.active && summaryHover.hovered
        ToolTip.delay: Tokens.anim.durations.small

        HoverHandler {
            id: summaryHover
        }
    }

    Toggle {
        visible: root.view === "wireless"
        Layout.preferredHeight: visible ? implicitHeight : 0
        label: Tr.trCtx("Enabled", "toggle label")
        checked: Nmcli.wifiEnabled
        toggle.onToggled: Nmcli.enableWifi(checked)
    }

    StyledRect {
        visible: root.view === "wireless"
        Layout.fillWidth: true
        Layout.topMargin: Tokens.spacing.extraSmall
        Layout.bottomMargin: Tokens.spacing.extraSmall
        implicitHeight: visible ? 1 : 0
        color: PanelTokens.color("hairline", Colours.palette, Colours.tPalette)
    }

    StyledText {
        visible: root.view === "wireless" && Nmcli.wifiEnabled && Nmcli.networks.length === 0
        Layout.fillWidth: true
        text: Nmcli.scanning ? Tr.tr("Searching for networks…") : Tr.tr("No networks found")
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.body.small
        wrapMode: Text.WordWrap
    }

    Repeater {
        visible: root.view === "wireless" && Nmcli.wifiEnabled
        model: ScriptModel {
            values: Nmcli.topNetworks(8)
        }

        RowLayout {
            id: networkItem

            required property Nmcli.AccessPoint modelData
            readonly property bool isConnecting: root.connectingToSsid === modelData.ssid
            readonly property bool loading: networkItem.isConnecting

            visible: root.view === "wireless" && Nmcli.wifiEnabled
            Layout.preferredHeight: visible ? implicitHeight : 0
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
                text: Icons.getNetworkIcon(networkItem.modelData.strength)
                color: networkItem.modelData.active
                    ? PanelTokens.color("focus", Colours.palette, Colours.tPalette)
                    : Colours.palette.m3onSurfaceVariant
            }

            MaterialIcon {
                visible: networkItem.modelData.isSecure
                text: "lock"
                fontStyle: Tokens.font.icon.small
            }

            StyledText {
                id: ssidLabel
                Layout.leftMargin: Tokens.spacing.extraSmall
                Layout.rightMargin: Tokens.spacing.extraSmall
                Layout.fillWidth: true
                text: networkItem.modelData.ssid
                elide: Text.ElideRight
                font: Tokens.font.body.builders.medium.weight(networkItem.modelData.active ? Font.Medium : Font.Normal).build()
                color: networkItem.modelData.active
                    ? PanelTokens.color("focus", Colours.palette, Colours.tPalette)
                    : Colours.palette.m3onSurface

                HoverHandler {
                    id: ssidHover
                }

                ToolTip.text: networkItem.modelData.ssid
                ToolTip.visible: ssidHover.hovered
                ToolTip.delay: Tokens.anim.durations.small
            }

            StyledRect {
                implicitWidth: implicitHeight
                implicitHeight: wirelessConnectIcon.implicitHeight + Tokens.padding.extraSmall

                radius: Tokens.rounding.full
                color: Qt.alpha(PanelTokens.color("focus", Colours.palette, Colours.tPalette), networkItem.modelData.active ? 1 : 0)

                CircularIndicator {
                    anchors.fill: parent
                    running: networkItem.loading
                }

                PopoutAction {
                    color: networkItem.modelData.active ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                    Accessible.name: networkItem.modelData.active ? Tr.tr("Disconnect network") : Tr.tr("Connect network")
                    disabled: !!root.connectingToSsid || !Nmcli.wifiEnabled

                    onClicked: {
                        if (networkItem.modelData.active) {
                            Nmcli.disconnectFromNetwork();
                        } else {
                            const request = ++root.connectionRequest;
                            root.errorText = "";
                            root.connectingToSsid = networkItem.modelData.ssid;
                            connectionTimeout.restart();
                            NetworkConnection.handleConnect(networkItem.modelData, null, network => {
                                // Password is required - show password dialog
                                if (!root || root.connectionRequest !== request)
                                    return;
                                root.connectingToSsid = "";
                                connectionTimeout.stop();
                                root.popouts.wifiNetwork = {ssid: network.ssid, bssid: network.bssid, isSecure: network.isSecure};
                                root.passwordNetwork = network;
                                root.showPasswordDialog = true;
                                root.popouts.currentName = "wirelesspassword";
                            }, result => {
                                if (!root || root.connectionRequest !== request)
                                    return;
                                root.connectingToSsid = "";
                                connectionTimeout.stop();
                                if (!result?.success)
                                    root.errorText = result?.requiresSettings ? Tr.tr("This network needs enterprise setup. Open network settings.") : Tr.tr("Could not connect. Open settings for details.");
                            });

                            // Clear connecting state if connection succeeds immediately (saved profile)
                            // This is handled by the onActiveChanged connection below
                        }
                    }
                }

                MaterialIcon {
                    id: wirelessConnectIcon

                    anchors.centerIn: parent
                    animate: true
                    text: networkItem.modelData.active ? "link_off" : "link"
                    color: networkItem.modelData.active ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface

                    opacity: networkItem.loading ? 0 : 1

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                }
            }
        }
    }

    StyledRect {
        visible: root.view === "wireless"
        Layout.preferredHeight: visible ? implicitHeight : 0
        Layout.topMargin: visible ? Tokens.spacing.small : 0
        Layout.fillWidth: true
        implicitHeight: rescanBtn.implicitHeight + Tokens.padding.small

        radius: Tokens.rounding.full
        color: PanelTokens.color("selected", Colours.palette, Colours.tPalette)

        PopoutAction {
            color: Colours.palette.m3onPrimaryContainer
            disabled: Nmcli.scanning || !Nmcli.wifiEnabled
            onClicked: Nmcli.rescanWifi()
        }

        RowLayout {
            id: rescanBtn

            anchors.centerIn: parent
            spacing: Tokens.spacing.small
            opacity: Nmcli.scanning ? 0 : 1

            MaterialIcon {
                id: scanIcon

                Layout.topMargin: Math.round(fontInfo.pointSize * 0.0575)
                animate: true
                text: "wifi_find"
                color: Colours.palette.m3onPrimaryContainer
            }

            StyledText {
                Layout.topMargin: -Math.round(scanIcon.fontInfo.pointSize * 0.0575)
                text: Tr.tr("Rescan networks")
                color: Colours.palette.m3onPrimaryContainer
            }

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }

        CircularIndicator {
            anchors.centerIn: parent
            strokeWidth: Tokens.padding.extraSmall / 2
            bgColour: "transparent"
            implicitSize: parent.implicitHeight - Tokens.padding.large
            running: Nmcli.scanning
        }
    }

    // Ethernet section
    PanelHeading {
        visible: root.view === "ethernet"
        Layout.fillWidth: true
        title: Tr.tr("Ethernet")
        icon: "lan"
    }

    StyledText {
        visible: root.view === "ethernet"
        Layout.preferredHeight: visible ? implicitHeight : 0
        Layout.topMargin: visible ? Tokens.spacing.small : 0
        Layout.rightMargin: Tokens.padding.extraSmall
        text: Tr.trN("%n device available", "%n devices available", Nmcli.ethernetDevices.length)
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.body.small
    }

    StyledText {
        visible: root.view === "ethernet" && Nmcli.ethernetDevices.length === 0
        Layout.fillWidth: true
        text: Tr.tr("No Ethernet devices found")
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.body.small
        wrapMode: Text.WordWrap
    }

    Repeater {
        visible: root.view === "ethernet"
        model: ScriptModel {
            values: [...Nmcli.ethernetDevices].sort((a, b) => {
                if (a.connected !== b.connected)
                    return b.connected - a.connected;
                return (a.iface || "").localeCompare(b.iface || "");
            }).slice(0, 8)
        }

        RowLayout {
            id: ethernetItem

            required property var modelData
            readonly property bool loading: false

            visible: root.view === "ethernet"
            Layout.preferredHeight: visible ? implicitHeight : 0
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
                text: "cable"
                color: ethernetItem.modelData.connected
                    ? PanelTokens.color("focus", Colours.palette, Colours.tPalette)
                    : Colours.palette.m3onSurfaceVariant
            }

            StyledText {
                id: interfaceLabel
                Layout.leftMargin: Tokens.spacing.extraSmall
                Layout.rightMargin: Tokens.spacing.extraSmall
                Layout.fillWidth: true
                text: ethernetItem.modelData.iface || Tr.trCtx("Unknown", "unknown network interface")
                elide: Text.ElideRight
                font: Tokens.font.body.builders.medium.weight(ethernetItem.modelData.connected ? Font.Medium : Font.Normal).build()
                color: ethernetItem.modelData.connected
                    ? PanelTokens.color("focus", Colours.palette, Colours.tPalette)
                    : Colours.palette.m3onSurface

                HoverHandler {
                    id: interfaceHover
                }

                ToolTip.text: ethernetItem.modelData.iface ?? ""
                ToolTip.visible: interfaceHover.hovered
                ToolTip.delay: Tokens.anim.durations.small
            }

            StyledRect {
                implicitWidth: implicitHeight
                implicitHeight: connectIcon.implicitHeight + Tokens.padding.extraSmall

                radius: Tokens.rounding.full
                color: Qt.alpha(PanelTokens.color("focus", Colours.palette, Colours.tPalette), ethernetItem.modelData.connected ? 1 : 0)

                CircularIndicator {
                    anchors.fill: parent
                    running: ethernetItem.loading
                }

                PopoutAction {
                    color: ethernetItem.modelData.connected ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                    disabled: ethernetItem.loading

                    onClicked: {
                        if (ethernetItem.modelData.connected && ethernetItem.modelData.connection) {
                            Nmcli.disconnectEthernet(ethernetItem.modelData.connection, () => {});
                        } else {
                            Nmcli.connectEthernet(ethernetItem.modelData.connection || "", ethernetItem.modelData.iface || "", () => {});
                        }
                    }
                }

                MaterialIcon {
                    id: connectIcon

                    anchors.centerIn: parent
                    animate: true
                    text: ethernetItem.modelData.connected ? "link_off" : "link"
                    color: ethernetItem.modelData.connected ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface

                    opacity: ethernetItem.loading ? 0 : 1

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                }
            }
        }
    }

    IconTextButton {
        Layout.fillWidth: true
        text: Tr.tr("Open network settings")
        icon: "settings"
        onClicked: root.popouts.detachRequested("network")
    }
    Connections {
        function onConnectionFailed(ssid: string): void {
            if (ssid !== root.connectingToSsid)
                return;
            root.connectingToSsid = "";
            connectionTimeout.stop();
            root.errorText = Tr.tr("Could not connect. Open settings for details.");
        }
        function onWifiEnabledChanged(): void {
            if (!Nmcli.wifiEnabled) {
                root.connectionRequest++;
                root.connectingToSsid = "";
                connectionTimeout.stop();
            }
        }
        function onActiveChanged(): void {
            if (Nmcli.active && root.connectingToSsid === Nmcli.active.ssid) {
                root.connectingToSsid = "";
                // Close password dialog if we successfully connected
                if (root.showPasswordDialog && root.passwordNetwork && Nmcli.active.ssid === root.passwordNetwork.ssid) {
                    root.showPasswordDialog = false;
                    root.passwordNetwork = null;
                    if (root.popouts.currentName === "wirelesspassword") {
                        root.popouts.currentName = "network";
                    }
                }
            }
        }

        function onScanningChanged(): void {
            if (!Nmcli.scanning)
                scanIcon.rotation = 0;
        }

        target: Nmcli
    }

    Connections {
        function onCurrentNameChanged(): void {
            // Clear password network when leaving password dialog
            if (root.popouts.currentName !== "wirelesspassword" && root.showPasswordDialog) {
                root.showPasswordDialog = false;
                root.passwordNetwork = null;
            }
        }

        target: root.popouts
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
