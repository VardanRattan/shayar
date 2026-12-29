import QtQuick
import Shayar.Config
import qs.services

StyledRect {
    id: root

    // Solid elevated inner cards sitting inside the translucent glassy outer drawer slab.
    property bool edge: false
    property bool emphasized: false
    readonly property int inset: Tokens.padding.large

    radius: 12
    topRightRadius: 12
    color: emphasized
        ? Colours.palette.m3surfaceContainerHigh
        : Colours.palette.m3surfaceContainer
    border.width: 1
    border.color: Qt.alpha(
        emphasized ? Colours.palette.m3primary : Colours.palette.m3outlineVariant,
        emphasized ? 0.50 : 0.28
    )
}
