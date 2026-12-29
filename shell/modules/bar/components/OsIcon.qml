import QtQuick
import Quickshell
import Shayar.Config
import qs.components
import qs.components.effects
import qs.services

StyledRect {
    id: root

    implicitWidth: Tokens.sizes.bar.innerWidth
    implicitHeight: implicitWidth
    radius: Math.round(implicitWidth / 2)
    topRightRadius: Math.round(implicitWidth / 2)
    color: Colours.palette.m3primary
    Accessible.name: "Shayar"

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            const screenState = ShellState.forActive();
            screenState.launcher = !screenState.launcher;
        }
    }

    Image {
        anchors.centerIn: parent
        source: "file://" + Quickshell.shellPath("assets/logo.svg")
        width: root.implicitWidth - Tokens.padding.small * 2
        height: width
        sourceSize.width: width
        sourceSize.height: height
    }
}
