import QtQuick
import QtQuick.Layouts
import Quickshell
import Shayar.Config
import Shayar.I18n
import qs.components
import qs.services
import qs.modules.nexus.common
import qs.modules.launcher.services

PageBase {
    id: root

    title: Tr.tr("Colours")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.cappedWidth
        spacing: Tokens.spacing.medium

        PanelSurface {
            Layout.fillWidth: true
            implicitHeight: swatches.implicitHeight + inset * 2

            RowLayout {
                id: swatches
                anchors.fill: parent
                anchors.margins: parent.inset
                spacing: Tokens.spacing.small

                Repeater {
                    model: [Colours.palette.m3primary, Colours.palette.m3secondary, Colours.palette.m3tertiary, Colours.palette.m3surface]

                    StyledRect {
                        required property color modelData
                        Layout.fillWidth: true
                        implicitHeight: PanelTokens.values.row_height ?? Tokens.padding.extraLarge
                        radius: Tokens.rounding.medium
                        color: modelData
                        border.width: 1
                        border.color: PanelTokens.color("hairline", Colours.palette, Colours.tPalette)
                    }
                }
            }
        }

        SectionHeader { text: Tr.tr("Palette") }

        Repeater {
            model: Schemes.list
            RowButton {
                required property var modelData
                text: modelData.name === "dynamic" ? Tr.tr("Follow wallpaper") : Tr.tr("Shayar accent")
                icon: modelData.name === "dynamic" ? "wallpaper" : "palette"
                trailingIcon: Colours.scheme === modelData.name && Colours.flavour === modelData.flavour ? "check" : ""
                onClicked: Quickshell.execDetached(["shayar-scheme", "set", "-n", modelData.name, "-f", modelData.flavour, "-m", "dark"])
            }
        }

        SectionHeader { text: Tr.tr("Colour style") }

        Repeater {
            model: M3Variants.list
            RowButton {
                required property var modelData
                text: modelData.name
                icon: "tonality"
                trailingIcon: Colours.variant === modelData.variant ? "check" : ""
                onClicked: Quickshell.execDetached(["shayar-scheme", "set", "-v", modelData.variant, "-m", "dark"])
            }
        }
    }
}
