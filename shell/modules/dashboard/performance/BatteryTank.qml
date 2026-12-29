import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Shayar.Config
import Shayar.I18n
import Shayar.Services
import qs.components
import qs.services
import qs.utils

PanelSurface {
    id: root

    property real animPerc: UPower.displayDevice.percentage
    readonly property bool charging: [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].includes(UPower.displayDevice.state)
    readonly property color accent: charging ? Colours.palette.m3primary : (animPerc <= 0.2 ? Colours.palette.m3error : Colours.palette.m3tertiary)

    implicitWidth: Config.dashboard.performance.showCpu || (Config.dashboard.performance.showGpu && Gpu.type !== GpuType.None) || Config.dashboard.performance.showStorage || Config.dashboard.performance.showMemory ? Tokens.sizes.dashboard.perfBattWidth : Tokens.sizes.dashboard.perfBattWidthSingle
    implicitHeight: Tokens.sizes.dashboard.perfBattHeight

    Behavior on animPerc {
        Anim {}
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.inset
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.extraSmall

            MaterialIcon {
                text: root.charging ? "bolt" : "battery_full"
                color: root.accent
                fontStyle: Tokens.font.icon.medium
                fill: 1
            }

            StyledText {
                Layout.fillWidth: true
                text: Tr.tr("Battery")
                font: Tokens.font.title.small
                color: Colours.palette.m3onSurface
                elide: Text.ElideRight
            }
        }

        // Precision vertical charge gauge
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Tokens.spacing.extraSmall
            Layout.bottomMargin: Tokens.spacing.extraSmall

            StyledRect {
                anchors.fill: parent
                radius: Tokens.rounding.medium
                color: Colours.tPalette.m3surfaceContainerHigh
                clip: true

                StyledRect {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: Math.max(4, Math.round(parent.height * Math.max(0, Math.min(1, root.animPerc))))
                    radius: Tokens.rounding.small
                    color: Qt.alpha(root.accent, 0.22)

                    StyledRect {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 2
                        color: root.accent
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 2

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Strings.percentOne(UPower.displayDevice.percentage)
                        font: Tokens.font.mono.builders.large.size(22).weight(Font.DemiBold).build()
                        color: root.accent
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        visible: UPower.displayDevice.changeRate > 0
                        text: `${UPower.displayDevice.changeRate.toFixed(1)} W`
                        font: Tokens.font.mono.small
                        color: Colours.palette.m3onSurfaceVariant
                    }
                }
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: {
                if (UPower.displayDevice.state === UPowerDeviceState.FullyCharged)
                    return Tr.trCtx("Full", "battery state");

                if (root.charging)
                    return Tr.trCtx("Charging", "battery state");

                const s = UPower.displayDevice.timeToEmpty;
                if (s === 0)
                    return "—";

                const hr = Math.floor(s / 3600);
                const min = Math.floor((s % 3600) / 60);
                if (hr > 0)
                    return Tr.trCtx("%1h %2m", "battery time remaining").arg(hr).arg(min);

                return Tr.trCtx("%1m", "battery time remaining").arg(min);
            }
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.mono.small
            animate: true
        }
    }
}
