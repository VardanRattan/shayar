import QtQuick
import QtQuick.Layouts
import Shayar.Components
import Shayar.Config
import Shayar.I18n
import Shayar.Services
import qs.components
import qs.services

PanelSurface {
    id: root

    implicitWidth: Tokens.sizes.dashboard.perfNetworkCardWidth
    implicitHeight: Tokens.sizes.dashboard.perfNetworkCardHeight
    clip: true

    ServiceRef {
        service: NetworkUsage
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: root.inset
        spacing: 0

        RowLayout {
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "swap_vert"
                color: Colours.palette.m3primary
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                text: Tr.tr("Network")
                font: Tokens.font.title.small
                color: Colours.palette.m3onSurface
            }
        }

        // Sparkline graph inside a recessed, clipped well with clean baseline.
        StyledRect {
            Layout.topMargin: Tokens.spacing.small
            Layout.bottomMargin: Tokens.spacing.small
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 68
            radius: 8
            color: Qt.alpha(Colours.palette.m3surfaceContainerHigh, 0.55)
            border.width: 1
            border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.24)
            clip: true

            SparklineItem {
                id: sparkline

                property real targetMax: Math.max(NetworkUsage.downloadBuffer.maximum, NetworkUsage.uploadBuffer.maximum, 1024)
                property real smoothMax: targetMax

                anchors.fill: parent
                anchors.margins: 8
                line1: NetworkUsage.uploadBuffer
                line1Color: Colours.palette.m3secondary
                line1FillAlpha: 0.18
                line2: NetworkUsage.downloadBuffer
                line2Color: Colours.palette.m3tertiary
                line2FillAlpha: 0.26
                maxValue: Math.max(1024, smoothMax * 1.15)
                historyLength: NetworkUsage.historyLength

                Connections {
                    function onValuesChanged(): void {
                        sparkline.targetMax = Math.max(NetworkUsage.downloadBuffer.maximum, NetworkUsage.uploadBuffer.maximum, 1024);
                        slideAnim.restart();
                    }

                    target: NetworkUsage.downloadBuffer
                }

                Connections {
                    function onValuesChanged(): void {
                        sparkline.targetMax = Math.max(NetworkUsage.downloadBuffer.maximum, NetworkUsage.uploadBuffer.maximum, 1024);
                    }

                    target: NetworkUsage.uploadBuffer
                }

                NumberAnimation {
                    id: slideAnim

                    target: sparkline
                    property: "slideProgress"
                    from: 0
                    to: 1
                    easing.type: Easing.Linear
                    duration: GlobalConfig.dashboard.resourceUpdateInterval
                }

                Behavior on smoothMax {
                    Anim {}
                }
            }

            // "Collecting data" placeholder
            StyledText {
                anchors.centerIn: parent
                text: Tr.tr("Collecting data...")
                font: Tokens.font.mono.builders.small.scale(0.88).build()
                color: Colours.palette.m3onSurfaceVariant
                visible: NetworkUsage.downloadBuffer.count < 2
            }
        }

        // Download row
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "download"
                color: Colours.palette.m3tertiary
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                text: Tr.trCtx("Download", "network throughput")
                font: Tokens.font.mono.small
                color: Colours.palette.m3onSurfaceVariant
            }

            Item {
                Layout.fillWidth: true
            }

            StyledText {
                text: Units.formatBytes(NetworkUsage.downloadSpeed ?? 0, true)
                font: Tokens.font.mono.small
                color: Colours.palette.m3tertiary
            }
        }

        // Upload row
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "upload"
                color: Colours.palette.m3secondary
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                text: Tr.trCtx("Upload", "network throughput")
                font: Tokens.font.mono.small
                color: Colours.palette.m3onSurfaceVariant
            }

            Item {
                Layout.fillWidth: true
            }

            StyledText {
                text: Units.formatBytes(NetworkUsage.uploadSpeed ?? 0, true)
                font: Tokens.font.mono.small
                color: Colours.palette.m3secondary
            }
        }

        // Session totals
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "history"
                color: Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                text: Tr.trCtx("Total", "total network data transferred")
                font: Tokens.font.mono.small
                color: Colours.palette.m3onSurfaceVariant
            }

            Item {
                Layout.fillWidth: true
            }

            StyledText {
                text: {
                    const downText = Units.formatBytes(NetworkUsage.downloadTotal ?? 0);
                    const upText = Units.formatBytes(NetworkUsage.uploadTotal ?? 0);
                    // TRANSLATORS: %1 = downloaded total, %2 = uploaded total
                    return Tr.tr("↓%1 ↑%2").arg(downText).arg(upText);
                }
                font: Tokens.font.mono.small
                color: Colours.palette.m3onSurfaceVariant
            }
        }
    }
}
