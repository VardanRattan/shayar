pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Shayar
import Shayar.Services
import Shayar.Config
import qs.components
import qs.components.widgets
import qs.services

PanelSurface {
    id: root
    readonly property bool playing: visible && (Players.active?.isPlaying ?? false)

    implicitWidth: Tokens.sizes.dashboard.mediaSectionWidth
    implicitHeight: layout.implicitHeight + root.inset * 2

    Loader {
        active: root.playing
        sourceComponent: ServiceRef { service: Audio.cava }
    }

    ColumnLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: root.inset
        spacing: Tokens.spacing.medium

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ClippingRectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height, Tokens.sizes.dashboard.mediaCoverArtSize)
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

        // Compact audio visualiser strip (stays restrained when paused).
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 32

            Row {
                id: barsRow
                readonly property int barCount: Math.max(8, Math.min(28, GlobalConfig.services.visualiserBars))
                readonly property real gap: 3
                readonly property real barW: Math.max(2, (barsRow.width - (barCount - 1) * gap) / barCount)

                anchors.fill: parent
                spacing: gap

                Repeater {
                    model: barsRow.barCount

                    StyledRect {
                        required property int index
                        width: barsRow.barW
                        height: root.playing
                            ? Math.max(3, Math.round(barsRow.height * Math.min(1, Audio.cava.values[index] ?? 0)))
                            : 3
                        y: barsRow.height - height
                        radius: 2
                        color: Colours.palette.m3primary
                        opacity: root.playing ? 0.92 : 0.25
                    }
                }
            }
        }
    }
}
