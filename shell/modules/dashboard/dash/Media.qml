pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Shayar.Components
import Shayar.Config
import Shayar.I18n
import Shayar.Services
import qs.components
import qs.components.controls
import qs.components.widgets
import qs.services
import qs.utils

Item {
    id: root

    property real playerProgress: {
        const active = Players.active;
        return active?.length ? Math.max(0, Math.min(1, (active.position % active.length) / active.length)) : 0;
    }

    anchors.fill: parent
    implicitWidth: Tokens.sizes.dashboard.mediaWidth

    Behavior on playerProgress {
        Anim {
            type: Anim.StandardLarge
        }
    }

    Timer {
        id: progressTimer
        running: root.visible && (Players.active?.isPlaying ?? false)
        interval: GlobalConfig.dashboard.mediaUpdateInterval
        triggeredOnStart: true
        repeat: true
        onTriggered: Players.active?.positionChanged()
    }

    // Release the native audio collector between playback sessions.
    Loader {
        active: progressTimer.running
        sourceComponent: ServiceRef {
            service: Audio.beatTracker
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        // Rounded-corner album art (ClippingRectangle ensures image pixels clip cleanly to 14px).
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(width, Math.max(120, Math.round(root.height * 0.48)))

            ClippingRectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height)
                height: width
                radius: 14
                color: Colours.palette.m3surfaceContainerHigh

                CoverArt {
                    anchors.fill: parent
                }

                StyledRect {
                    anchors.fill: parent
                    radius: 14
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.30)
                }
            }
        }

        // Compact track info
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Item {
                id: dashTitleWrap
                Layout.fillWidth: true
                implicitHeight: dashTitle.implicitHeight
                clip: true

                readonly property bool overflows: dashTitleMetrics.width > width
                readonly property real maxShift: Math.max(0, dashTitleMetrics.width - width + 12)

                TextMetrics {
                    id: dashTitleMetrics
                    font: dashTitle.font
                    text: dashTitle.text
                }

                StyledText {
                    id: dashTitle
                    width: dashTitleHover.hovered && dashTitleWrap.overflows ? dashTitleMetrics.width + 12 : dashTitleWrap.width
                    animate: !dashTitleHover.hovered
                    horizontalAlignment: dashTitleWrap.overflows ? Text.AlignLeft : Text.AlignHCenter
                    text: (Players.active?.trackTitle ?? Tr.tr("No media")) || Tr.tr("Unknown title")
                    color: Colours.palette.m3onSurface
                    font: Tokens.font.title.builders.small.weight(Font.DemiBold).build()
                    elide: dashTitleHover.hovered && dashTitleWrap.overflows ? Text.ElideNone : Text.ElideRight

                    SequentialAnimation on x {
                        running: dashTitleHover.hovered && dashTitleWrap.overflows
                        loops: Animation.Infinite
                        onRunningChanged: if (!running) dashTitle.x = 0

                        PauseAnimation { duration: 350 }
                        NumberAnimation {
                            to: -dashTitleWrap.maxShift
                            duration: Math.max(900, dashTitleWrap.maxShift * 26)
                            easing.type: Easing.InOutSine
                        }
                        PauseAnimation { duration: 700 }
                        NumberAnimation {
                            to: 0
                            duration: Math.max(600, dashTitleWrap.maxShift * 16)
                            easing.type: Easing.InOutSine
                        }
                    }
                }

                HoverHandler {
                    id: dashTitleHover
                }
            }

            StyledText {
                Layout.fillWidth: true
                animate: true
                horizontalAlignment: Text.AlignHCenter
                text: (Players.active?.trackArtist ?? Tr.tr("Nothing playing")) || Tr.tr("Unknown artist")
                color: Colours.palette.m3primary
                font: Tokens.font.body.small
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                visible: !!Players.active?.trackAlbum && Players.active.trackAlbum !== Players.active.trackTitle
                animate: true
                horizontalAlignment: Text.AlignHCenter
                text: Players.active?.trackAlbum ?? ""
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.body.small
                elide: Text.ElideRight
            }
        }

        // Spacer pushes scrubber + controls neatly to the bottom of the card.
        Item {
            Layout.fillHeight: true
        }

        // Scrubber bar + mono timestamps
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            StyledRect {
                Layout.fillWidth: true
                implicitHeight: 4
                radius: 2
                color: Qt.alpha(Colours.palette.m3outlineVariant, 0.35)
                clip: true

                StyledRect {
                    height: parent.height
                    width: Math.max(0, Math.round(parent.width * root.playerProgress))
                    radius: 2
                    color: Colours.palette.m3primary
                }
            }

            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    text: {
                        const p = Math.max(0, Math.floor(Players.active?.position ?? 0));
                        return `${Math.floor(p / 60)}:${String(p % 60).padStart(2, "0")}`;
                    }
                    font: Tokens.font.mono.builders.small.scale(0.84).build()
                    color: Colours.palette.m3onSurfaceVariant
                }

                Item {
                    Layout.fillWidth: true
                }

                StyledText {
                    text: {
                        const l = Math.max(0, Math.floor(Players.active?.length ?? 0));
                        return l > 0 ? `${Math.floor(l / 60)}:${String(l % 60).padStart(2, "0")}` : "—:—";
                    }
                    font: Tokens.font.mono.builders.small.scale(0.84).build()
                    color: Colours.palette.m3onSurfaceVariant
                }
            }
        }

        // Clean transport row matching Shayar's 8px rounded-square control geometry.
        ButtonRow {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            IconButton {
                type: IconButton.Tonal
                icon: "skip_previous"
                isRound: false
                radius: 8
                shapeMorph: false
                disabled: !Players.active?.canGoPrevious
                onClicked: Players.active?.previous()
            }

            IconButton {
                fillWidth: true
                icon: Players.active?.isPlaying ? "pause" : "play_arrow"
                isRound: false
                radius: 8
                shapeMorph: false
                checked: Players.active?.isPlaying ?? false
                disabled: !Players.active?.canTogglePlaying
                onClicked: Players.active?.togglePlaying()
            }

            IconButton {
                type: IconButton.Tonal
                icon: "skip_next"
                isRound: false
                radius: 8
                shapeMorph: false
                disabled: !Players.active?.canGoNext
                onClicked: Players.active?.next()
            }
        }
    }
}
