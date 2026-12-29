pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Shayar.Config
import Shayar.I18n
import Shayar.Services
import qs.components
import qs.components.controls
import qs.components.widgets
import qs.services
import qs.utils

PanelSurface {
    id: root

    readonly property bool sessionControlsShown: GlobalConfig.lock.enableSessionControls && hover.hovered
    readonly property real fontScale: {
        const diff = width / 391 - 1;
        return 1 + Math.pow(Math.abs(diff), 0.8) * Math.sign(diff);
    }

    implicitHeight: layout.implicitHeight + root.inset * 2

    ServiceRef { service: Cpu }
    ServiceRef { service: Memory }
    ServiceRef { service: Storage }

    HoverHandler {
        id: hover
        enabled: GlobalConfig.lock.enableSessionControls
    }

    Item {
        anchors.fill: parent
        clip: true

        Item {
            anchors.fill: parent
            anchors.margins: root.inset

            Translate {
                id: resourcesTranslate
                y: root.sessionControlsShown ? root.height : 0
                Behavior on y { Anim {} }
            }

            Translate {
                id: buttonsTranslate
                y: root.sessionControlsShown ? 0 : -root.height
                Behavior on y { Anim {} }
            }

            RowLayout {
                id: layout

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Tokens.spacing.medium

                transform: resourcesTranslate
                opacity: root.sessionControlsShown ? 0 : 1
                Behavior on opacity { Anim {} }

                RingMeter {
                    icon: "memory"
                    label: "CPU"
                    subLabel: isNaN(Cpu.temperature) ? "" : Units.formatSensorTemp(Cpu.temperature)
                    value: Cpu.percentage
                    accent: Colours.palette.m3primary
                    alert: Cpu.temperature > 90
                }

                RingMeter {
                    icon: "memory_alt"
                    label: "MEM"
                    value: Memory.percentage
                    accent: Colours.palette.m3tertiary
                }

                RingMeter {
                    icon: "hard_drive"
                    label: "DISK"
                    value: Storage.percentage
                    accent: Colours.palette.m3secondary
                }
            }

            RowLayout {
                id: buttonsLayout

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Tokens.spacing.medium

                transform: buttonsTranslate
                opacity: root.sessionControlsShown ? 1 : 0
                Behavior on opacity { Anim {} }

                SessionButton {
                    icon: Config.session.icons.logout
                    command: Config.session.commands.logout
                }
                SessionButton {
                    icon: Config.session.icons.shutdown
                    command: Config.session.commands.shutdown
                }
                SessionButton {
                    icon: Config.session.icons.hibernate
                    command: Config.session.commands.hibernate
                }
                SessionButton {
                    icon: Config.session.icons.reboot
                    command: Config.session.commands.reboot
                }
            }
        }
    }

    component SessionButton: IconButton {
        required property list<string> command

        function exec(): void {
            if (!SessionManager.exec(command))
                Quickshell.execDetached(command);
        }

        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(72, width)

        inactiveColour: activeFocus ? Colours.palette.m3secondaryContainer : Colours.tPalette.m3surfaceContainerHigh
        inactiveOnColour: activeFocus ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface
        radius: 10
        font: Tokens.font.icon.large
        onClicked: exec()
    }

    component RingMeter: ColumnLayout {
        id: meter

        required property string icon
        required property string label
        required property real value
        required property color accent
        property string subLabel: ""
        property bool alert: false

        Layout.fillWidth: true
        spacing: 6

        CircularProgress {
            Layout.alignment: Qt.AlignHCenter
            implicitSize: Math.max(68, Math.min(92, Math.round(root.width * 0.24)))
            strokeWidth: 4
            startAngle: -225
            sweepAngle: 270
            fgColour: meter.alert ? Colours.palette.m3error : meter.accent
            value: isNaN(meter.value) ? 0 : Math.max(0, Math.min(1, meter.value))

            Behavior on clampedVal {
                Anim {}
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0

                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: meter.icon
                    color: meter.alert ? Colours.palette.m3error : meter.accent
                    fontStyle: Tokens.font.icon.small
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: isNaN(meter.value) ? "—" : Strings.percentOne(meter.value)
                    font: Tokens.font.mono.builders.small.weight(Font.DemiBold).build()
                    color: Colours.palette.m3onSurface
                }
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: meter.subLabel ? `${meter.label} · ${meter.subLabel}` : meter.label
            font: Tokens.font.mono.builders.small.scale(0.84).letterSpacing(0.8).build()
            color: meter.alert ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
        }
    }
}
