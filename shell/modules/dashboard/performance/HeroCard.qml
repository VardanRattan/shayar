import QtQuick
import QtQuick.Layouts
import Shayar.Config
import Shayar.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils

PanelSurface {
    id: root

    required property string icon
    required property string label
    required property string subLabel
    required property color accent
    required property real usage
    required property real temperature
    property string powerText: ""
    property var coreUsages: []

    implicitWidth: Tokens.sizes.dashboard.perfHeroCardWidth
    implicitHeight: layout.implicitHeight + root.inset * 2

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: root.inset
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            StyledRect {
                implicitWidth: 34
                implicitHeight: 34
                radius: Tokens.rounding.small
                color: Qt.alpha(root.accent, 0.16)

                MaterialIcon {
                    anchors.centerIn: parent
                    text: root.icon
                    color: root.accent
                    fontStyle: Tokens.font.icon.medium
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    text: root.label
                    font: Tokens.font.title.medium
                    color: Colours.palette.m3onSurface
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.subLabel
                    font: Tokens.font.mono.builders.small.scale(0.9).build()
                    color: Colours.palette.m3onSurfaceVariant
                    elide: Text.ElideRight
                }
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                spacing: 0

                StyledText {
                    Layout.alignment: Qt.AlignRight
                    text: isNaN(root.usage) ? "—" : Strings.percentOne(root.usage)
                    font: Tokens.font.mono.builders.large.size(26).weight(Font.DemiBold).build()
                    color: root.accent
                }

                StyledText {
                    Layout.alignment: Qt.AlignRight
                    visible: root.powerText !== ""
                    text: root.powerText
                    font: Tokens.font.mono.builders.small.scale(0.88).build()
                    color: Colours.palette.m3onSurfaceVariant
                }
            }
        }

        StyledProgressBar {
            Layout.fillWidth: true
            value: isNaN(root.usage) ? 0 : Math.max(0, Math.min(1, root.usage))
            implicitHeight: 6
            fgColour: root.accent
            indeterminate: isNaN(root.usage)
        }

        // Compact per-core utilization spark bars (shown only when supplied).
        Row {
            Layout.fillWidth: true
            Layout.preferredHeight: 22
            Layout.topMargin: 2
            Layout.bottomMargin: 2
            visible: root.coreUsages.length > 0
            spacing: 2
            height: 22

            Repeater {
                model: root.coreUsages

                StyledRect {
                    required property real modelData
                    width: Math.max(2, (parent.width - Math.max(0, root.coreUsages.length - 1) * 2) / Math.max(1, root.coreUsages.length))
                    height: Math.max(2, Math.round(22 * Math.max(0, Math.min(1, modelData))))
                    y: 22 - height
                    radius: 2
                    color: root.accent
                    opacity: 0.35 + 0.65 * Math.max(0, Math.min(1, modelData))
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: root.temperature > 90 ? "thermometer_alert" : "thermometer"
                color: root.temperature > 90 ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.small
            }

            StyledText {
                text: isNaN(root.temperature) ? "—" : Units.formatSensorTemp(root.temperature)
                font: Tokens.font.mono.small
                color: root.temperature > 90 ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
            }

            StyledProgressBar {
                Layout.fillWidth: true
                value: isNaN(root.temperature) ? 0 : Math.max(0, Math.min(1, root.temperature / 100))
                implicitHeight: 4
                fgColour: root.temperature > 90 ? Colours.palette.m3error : Qt.alpha(root.accent, 0.7)
                indeterminate: isNaN(root.temperature)
            }
        }
    }
}
