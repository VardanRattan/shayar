pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Shayar.Components
import Shayar.Config
import Shayar.I18n
import Shayar.State
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus
import qs.modules.bar.popouts as BarPopouts

PanelSurface {
    id: root

    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts

    readonly property var quickToggles: {
        const order = ["mic", "dnd", "gameMode", "settings", "vpn"];
        const seenIds = new Set();
        const items = Config.utilities.quickToggles.values.filter(item => {
            if (!item.enabled || seenIds.has(item.id) || !order.includes(item.id))
                return false;

            seenIds.add(item.id);

            if (item.id === "vpn")
                return GlobalConfig.utilities.vpn.selectedProvider.length > 0;

            return true;
        });
        items.sort((a, b) => order.indexOf(a.id) - order.indexOf(b.id));
        return items;
    }
    readonly property int splitIndex: Math.ceil(quickToggles.length / 2)
    readonly property bool needExtraRow: quickToggles.length > 6

    implicitHeight: layout.implicitHeight + root.inset * 2

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: root.inset
        spacing: Tokens.spacing.medium

        PanelHeading {
            Layout.fillWidth: true
            title: Tr.tr("Quick toggles")
            icon: "tune"
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 4
            columnSpacing: Tokens.spacing.small
            rowSpacing: Tokens.spacing.small

            Repeater {
                model: root.quickToggles

                delegate: DelegateChooser {
                    role: "id"

                    DelegateChoice {
                        roleValue: "wifi"
                        delegate: Toggle {
                            icon: "wifi"
                            checked: Nmcli.wifiEnabled
                            onClicked: Nmcli.toggleWifi()
                        }
                    }
                    DelegateChoice {
                        roleValue: "bluetooth"
                        delegate: Toggle {
                            icon: "bluetooth"
                            checked: Bluetooth.defaultAdapter?.enabled ?? false
                            onClicked: {
                                const adapter = Bluetooth.defaultAdapter;
                                if (adapter)
                                    adapter.enabled = !adapter.enabled;
                            }
                        }
                    }
                    DelegateChoice {
                        roleValue: "mic"
                        delegate: Toggle {
                            icon: "mic"
                            checked: !Audio.sourceMuted
                            onClicked: {
                                const audio = Audio.source?.audio;
                                if (audio)
                                    audio.muted = !audio.muted;
                            }
                        }
                    }
                    DelegateChoice {
                        roleValue: "settings"
                        delegate: Toggle {
                            icon: "settings"
                            inactiveOnColour: Colours.palette.m3onSurfaceVariant
                            isToggle: false
                            onClicked: {
                                root.screenState.utilities = false;
                                WindowFactory.create();
                            }
                        }
                    }
                    DelegateChoice {
                        roleValue: "gameMode"
                        delegate: Toggle {
                            icon: "gamepad"
                            checked: RuntimeState.gameMode
                            onClicked: RuntimeState.gameMode = !RuntimeState.gameMode
                        }
                    }
                    DelegateChoice {
                        roleValue: "wallpaperPlaying"
                        delegate: Toggle {
                            icon: "smart_display"
                            checked: PersistentState.wallpaperPlaying
                            onClicked: PersistentState.wallpaperPlaying = !PersistentState.wallpaperPlaying
                        }
                    }
                    DelegateChoice {
                        roleValue: "dnd"
                        delegate: Toggle {
                            icon: "notifications_off"
                            checked: PersistentState.doNotDisturb
                            onClicked: PersistentState.doNotDisturb = !PersistentState.doNotDisturb
                        }
                    }
                    DelegateChoice {
                        roleValue: "vpn"
                        delegate: Toggle {
                            icon: "vpn_key"
                            checked: VPN.connected && VPN.status.state !== "needs-auth" && VPN.status.state !== "error"
                            enabled: !VPN.connecting && !VPN.disconnecting
                            isToggle: VPN.status.state !== "needs-auth" && VPN.status.state !== "error"
                            inactiveOnColour: Colours.palette.m3onSurfaceVariant
                            onClicked: VPN.toggle()
                        }
                    }
                }
            }
        }
    }

    component Toggle: IconButton {
        Layout.fillWidth: true
        inactiveColour: Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)
        border.width: checked ? 0 : 1
        border.color: Qt.alpha(PanelTokens.color("hairline", Colours.palette, Colours.tPalette), PanelTokens.values.separator_alpha ?? 0.12)
        isToggle: true
        isRound: false
        radius: 8
        shapeMorph: false
    }
}
