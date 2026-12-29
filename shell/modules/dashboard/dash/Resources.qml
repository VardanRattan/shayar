import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Shayar.Config
import Shayar.I18n
import Shayar.Services
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    anchors.top: parent.top
    anchors.bottom: parent.bottom

    implicitWidth: layout.implicitWidth + layout.anchors.margins * 2

    ServiceRef {
        service: Cpu
    }

    ServiceRef {
        service: Memory
    }

    ServiceRef {
        service: Storage
    }

    ColumnLayout {
        id: layout

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        Resource {
            icon: "memory"
            name: Tr.trCtx("CPU", "system resource")
            value: Cpu.percentage
        }

        Resource {
            icon: "memory_alt"
            name: Tr.trCtx("Memory", "system resource")
            value: Memory.percentage
            fgColour: Colours.palette.m3tertiary
        }

        Resource {
            icon: "hard_disk"
            name: Tr.trCtx("Storage", "system resource")
            value: Storage.percentage
            fgColour: Colours.palette.m3secondary
        }
    }

    component Resource: CircularProgress {
        id: res

        required property string icon
        required property string name

        Layout.fillHeight: true
        implicitSize: height
        strokeWidth: Math.max(3, Math.round(Tokens.sizes.dashboard.resourceProgressThickness * 0.7))
        Accessible.name: `${name} ${Math.round(value * 100)}%`
        ToolTip.text: `${name}: ${Math.round(value * 100)}%`
        ToolTip.visible: resourceHover.hovered
        ToolTip.delay: Tokens.anim.durations.small

        HoverHandler {
            id: resourceHover
        }

        Behavior on clampedVal {
            Anim {}
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 0

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                text: res.icon
                font: Tokens.font.icon.medium
                color: res.fgColour
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: `${Math.round(res.value * 100)}%`
                font: Tokens.font.mono.builders.small.scale(0.85).build()
                color: Colours.palette.m3onSurfaceVariant
            }
        }
    }
}
