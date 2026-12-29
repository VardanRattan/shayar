import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Shayar
import Shayar.Config
import qs.components
import qs.components.images
import qs.services
import qs.utils
import qs.modules.nexus.common

PageBase {
    id: root

    property string quickshellVersion

    title: qsTr("About")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // e.g. "Quickshell 0.3.0 (revision ...)"
        Process {
            running: true
            command: ["quickshell", "--version"]
            stdout: StdioCollector {
                onStreamFinished: root.quickshellVersion = text.trim().split(" ")[1] ?? ""
            }
        }

        // Hero
        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: hero.implicitHeight + Tokens.padding.extraLarge * 2

            ColumnLayout {
                id: hero

                anchors.centerIn: parent
                width: parent.width - Tokens.padding.largeIncreased * 2
                spacing: Tokens.spacing.small

                Image {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredHeight: Tokens.sizes.dashboard.logoSize * 4
                    Layout.preferredWidth: Layout.preferredHeight
                    source: "file://" + Quickshell.env("HOME") + "/.config/shayar/wallpapers/default.png"
                    // The three handwritten lines in the lower right of the original 3840×2160 artwork.
                    sourceClipRect: Qt.rect(3110, 1410, 620, 660)
                    fillMode: Image.PreserveAspectFit
                    Accessible.name: "Shayar · ਸ਼ਾਇਰ · شاعر"
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: CUtils.version ? "Shayar " + CUtils.version : "Shayar"
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.body.medium
                }
            }
        }

        // System
        SectionHeader {
            text: qsTr("System")
        }

        InfoRow {
            first: true
            label: qsTr("Hostname")
            value: SysInfo.hostname
        }

        InfoRow {
            label: qsTr("Device")
            value: SysInfo.device
        }

        InfoRow {
            label: qsTr("Distro")
            value: SysInfo.osPrettyName || SysInfo.osName
        }

        InfoRow {
            label: qsTr("Kernel")
            value: SysInfo.kernel
        }

        InfoRow {
            last: true
            label: qsTr("Firmware")
            value: SysInfo.firmware
        }

        // Software
        SectionHeader {
            text: qsTr("Software")
        }

        InfoRow {
            first: true
            label: qsTr("Desktop Shell")
            value: CUtils.version ? `Shayar v${CUtils.version}` : "Shayar Shell"
        }

        InfoRow {
            label: qsTr("Compositor")
            value: "Hyprland"
        }

        InfoRow {
            label: qsTr("Shell Framework")
            value: root.quickshellVersion ? `Quickshell ${root.quickshellVersion}` : "Quickshell"
        }

        InfoRow {
            label: qsTr("CLI")
            value: "Shayar"
        }

        InfoRow {
            last: true
            label: qsTr("Qt")
            value: CUtils.qtVersion || "…"
        }

    }
}
