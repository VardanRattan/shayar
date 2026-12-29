import QtQuick
import QtQuick.Layouts
import Shayar.Config
import Shayar.I18n
import Shayar.Services
import qs.components
import qs.components.controls
import qs.services
import qs.utils

PanelSurface {
    id: root

    readonly property color accent: Colours.palette.m3tertiary

    implicitWidth: layout.implicitWidth + root.inset * 2
    implicitHeight: layout.implicitHeight + root.inset * 2

    ServiceRef {
        service: Memory
    }

    ColumnLayout {
        id: layout

        anchors.centerIn: parent
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.extraSmall

            MaterialIcon {
                text: "memory_alt"
                fill: 1
                color: root.accent
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                text: Tr.tr("Memory")
                font: Tokens.font.title.small
                color: Colours.palette.m3onSurface
            }
        }

        CircularProgress {
            Layout.topMargin: Tokens.spacing.extraSmall
            Layout.alignment: Qt.AlignHCenter
            implicitSize: usageColumn.implicitHeight + thickness + Tokens.padding.large * 2
            strokeWidth: 4
            startAngle: -225
            sweepAngle: 270

            fgColour: root.accent
            value: Memory.percentage

            Behavior on clampedVal {
                Anim {}
            }

            ColumnLayout {
                id: usageColumn

                anchors.centerIn: parent
                spacing: 0

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Strings.percentOne(Memory.percentage)
                    font: Tokens.font.mono.builders.large.size(20).weight(Font.DemiBold).build()
                    color: root.accent
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Tr.trCtx("used", "memory used")
                    font: Tokens.font.mono.builders.small.scale(0.85).build()
                    color: Colours.palette.m3onSurfaceVariant
                }
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: Units.formatKibUsage(Memory.used, Memory.total)
            font: Tokens.font.mono.small
            color: Colours.palette.m3onSurfaceVariant
        }
    }
}
