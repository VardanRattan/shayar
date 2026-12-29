pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Widgets
import Shayar.Config
import Shayar.I18n
import Shayar.Multimedia
import qs.components
import qs.components.filedialog
import qs.services
import qs.utils

RowLayout {
    id: root

    required property ScreenState screenState
    required property FileDialog facePicker

    anchors.fill: parent
    anchors.margins: Tokens.padding.large
    implicitHeight: Math.max(avatar.implicitHeight, identity.implicitHeight, battery.implicitHeight)
    spacing: Tokens.spacing.medium

    // True circular avatar badge with subtle primary ring halo (ClippingRectangle clips image pixels cleanly).
    Item {
        id: avatar

        Layout.alignment: Qt.AlignVCenter
        implicitWidth: Tokens.sizes.dashboard.logoSize + 10
        implicitHeight: implicitWidth

        StyledRect {
            anchors.fill: parent
            radius: Math.round(width / 2)
            color: "transparent"
            border.width: 2
            border.color: Qt.alpha(Colours.palette.m3primary, 0.65)
        }

        ClippingRectangle {
            anchors.fill: parent
            anchors.margins: 4
            radius: Math.round(width / 2)
            color: pfp.ready ? Colours.palette.m3surfaceContainerHigh : Colours.palette.m3primary

            Image {
                anchors.centerIn: parent
                visible: !pfp.ready
                source: "file://" + Quickshell.shellPath("assets/logo.svg")
                width: Math.max(20, parent.width - 10)
                height: width
                sourceSize.width: Math.round(width * ((QsWindow.window as QsWindow)?.devicePixelRatio ?? 1))
                sourceSize.height: Math.round(width * ((QsWindow.window as QsWindow)?.devicePixelRatio ?? 1))
                fillMode: Image.PreserveAspectFit
                smooth: true
            }

            Visual {
                id: pfp
                anchors.fill: parent
                source: `${Paths.home}/.face`
            }

            StyledRect {
                anchors.fill: parent
                radius: Math.round(width / 2)
                color: Qt.alpha(Colours.palette.m3scrim, pfp.ready ? 0.45 : 0.25)
                opacity: avatarMouse.containsMouse ? 1 : 0

                Behavior on opacity {
                    Anim {
                        type: Anim.FastEffects
                    }
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "edit"
                    color: Colours.palette.m3onPrimary
                    fontStyle: Tokens.font.icon.medium
                }
            }
        }

        MouseArea {
            id: avatarMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.screenState.dashboard = false;
                root.facePicker.open();
            }
        }
    }

    // Account name + compact live uptime line (zero redundant date).
    ColumnLayout {
        id: identity
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: 3

        StyledText {
            Layout.fillWidth: true
            text: Quickshell.env("USER") || "shayar"
            font: Tokens.font.title.builders.large.weight(Font.DemiBold).build()
            color: Colours.palette.m3onSurface
            elide: Text.ElideRight
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            StyledRect {
                implicitWidth: 6
                implicitHeight: 6
                radius: 3
                color: Colours.palette.m3primary
            }

            StyledText {
                Layout.fillWidth: true
                text: Tr.trCtx("up %1", "system uptime").arg(SysInfo.uptimeShort)
                font: Tokens.font.mono.builders.small.scale(0.88).build()
                color: Colours.palette.m3onSurfaceVariant
                elide: Text.ElideRight
            }
        }
    }

    // Clean minimal battery readout + micro charge bar (no chunky pill).
    ColumnLayout {
        id: battery
        Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        visible: UPower.displayDevice.isLaptopBattery
        spacing: 4

        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: 4

            MaterialIcon {
                text: UPower.onBattery ? "battery_5_bar" : "bolt"
                fontStyle: Tokens.font.icon.small
                color: UPower.onBattery ? Colours.palette.m3tertiary : Colours.palette.m3primary
            }

            StyledText {
                text: `${Math.round(UPower.displayDevice.percentage * 100)}%`
                font: Tokens.font.mono.builders.small.weight(Font.DemiBold).build()
                color: Colours.palette.m3onSurface
            }
        }

        StyledRect {
            Layout.alignment: Qt.AlignRight
            implicitWidth: 52
            implicitHeight: 3
            radius: 2
            color: Qt.alpha(Colours.palette.m3outlineVariant, 0.35)
            clip: true

            StyledRect {
                height: parent.height
                width: Math.max(2, Math.round(parent.width * Math.max(0, Math.min(1, UPower.displayDevice.percentage))))
                radius: 2
                color: UPower.onBattery ? Colours.palette.m3tertiary : Colours.palette.m3primary
            }
        }
    }
}
