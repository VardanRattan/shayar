pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import Shayar.Config
import Shayar.I18n
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property PopoutState popouts

    implicitWidth: Tokens.sizes.bar.audioWidth
    implicitHeight: layout.implicitHeight

    ButtonGroup {
        id: sinks
    }

    ButtonGroup {
        id: sources
    }

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacing.small

        PanelHeading {
            Layout.fillWidth: true
            title: Tr.tr("Audio")
            icon: "volume_up"
        }

        StyledText {
            visible: Audio.sinks.length > 0
            text: Tr.trCtx("Output device", "audio output device")
            font: Tokens.font.title.small
            color: Colours.palette.m3onSurfaceVariant
        }

        Repeater {
            model: Audio.sinks

            StyledRadioButton {
                id: control

                required property PwNode modelData

                Layout.fillWidth: true
                ButtonGroup.group: sinks
                checked: Audio.sink?.id === modelData.id
                onClicked: Audio.setAudioSink(modelData)
                text: modelData.description
                ToolTip.text: modelData.description
                ToolTip.visible: hovered || activeFocus
                ToolTip.delay: Tokens.anim.durations.small
            }
        }

        StyledText {
            visible: Audio.sinks.length === 0
            text: Tr.tr("No output devices found")
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
        }

        StyledText {
            Layout.topMargin: Tokens.spacing.small
            visible: Audio.sources.length > 0
            text: Tr.trCtx("Input device", "audio input device")
            font: Tokens.font.title.small
            color: Colours.palette.m3onSurfaceVariant
        }

        Repeater {
            model: Audio.sources

            StyledRadioButton {
                id: inputControl
                required property PwNode modelData

                Layout.fillWidth: true
                ButtonGroup.group: sources
                checked: Audio.source?.id === modelData.id
                onClicked: Audio.setAudioSource(modelData)
                text: modelData.description
                ToolTip.text: modelData.description
                ToolTip.visible: hovered || activeFocus
                ToolTip.delay: Tokens.anim.durations.small
            }
        }

        StyledText {
            visible: Audio.sources.length === 0
            text: Tr.tr("No input devices found")
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
        }

        RowLayout {
            Layout.topMargin: Tokens.spacing.small

            StyledText {
                Layout.fillWidth: true
                text: Tr.tr("Volume")
                font: Tokens.font.title.small
            }

            StyledText {
                text: Audio.muted ? Tr.tr("Muted") : `${Math.round(Audio.volume * 100)}%`
                font: Tokens.font.mono.medium
                color: Audio.muted
                    ? PanelTokens.color("destructive", Colours.palette, Colours.tPalette)
                    : PanelTokens.color("focus", Colours.palette, Colours.tPalette)
            }
        }

        CustomMouseArea {
            Layout.fillWidth: true
            implicitHeight: Tokens.padding.medium * 3

            onWheel: event => {
                if (event.angleDelta.y > 0)
                    Audio.incrementVolume();
                else if (event.angleDelta.y < 0)
                    Audio.decrementVolume();
            }

            StyledSlider {
                anchors.left: parent.left
                anchors.right: parent.right
                implicitHeight: parent.implicitHeight

                value: Audio.volume
                onInteraction: value => Audio.setVolume(value)
            }
        }

        IconTextButton {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small
            inactiveColour: Colours.palette.m3primaryContainer
            inactiveOnColour: Colours.palette.m3onPrimaryContainer
            verticalPadding: Tokens.padding.extraSmall
            text: Tr.tr("Open settings")
            icon: "settings"

            onClicked: root.popouts.detachRequested("audio")
        }
    }
}
