import QtQuick
import Shayar.Config
import qs.components
import qs.services

StyledRect {
    id: root

    required property ScreenState screenState

    implicitWidth: Tokens.sizes.bar.innerWidth
    implicitHeight: implicitWidth
    radius: Tokens.rounding.large
    color: stateLayer.containsMouse ? Colours.palette.m3errorContainer : "transparent"

    StateLayer {
        id: stateLayer
        // Cursed workaround to make the height larger than the parent
        anchors.fill: undefined
        anchors.centerIn: parent
        implicitWidth: implicitHeight
        implicitHeight: icon.implicitHeight + Tokens.padding.small
        radius: Tokens.rounding.full
        onClicked: root.screenState.session = !root.screenState.session
    }

    MaterialIcon {
        id: icon

        anchors.centerIn: parent

        text: "power_settings_new"
        color: stateLayer.containsMouse ? Colours.palette.m3onErrorContainer : Colours.palette.m3onSurfaceVariant
        fontStyle: Tokens.font.icon.builders.small.weight(Font.Bold).build()
    }
}
