pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Widgets
import Shayar.Config
import qs.components
import qs.components.images
import qs.services

ClippingRectangle {
    id: root
    radius: Tokens.rounding.medium
    color: Colours.palette.m3surfaceContainerHigh

    MaterialIcon {
        anchors.centerIn: parent
        text: "album"
        color: Colours.palette.m3onSurfaceVariant
        fontStyle: Tokens.font.icon.large
    }

    FadeImage {
        anchors.fill: parent
        source: Players.getArtUrl(Players.active)
    }
}
