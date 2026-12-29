import QtQuick
import Quickshell
import Quickshell.Widgets
import Shayar.Config
import qs.components
import qs.services
import qs.utils

Item {
    required property int centerWidth
    implicitWidth: Tokens.sizes.dashboard.logoSize * 2 + 8
    implicitHeight: implicitWidth

    StyledRect {
        anchors.fill: parent
        radius: Math.round(width / 2)
        color: "transparent"
        border.width: 2
        border.color: Qt.alpha(Colours.palette.m3primary, 0.70)
    }

    ClippingRectangle {
        anchors.fill: parent
        anchors.margins: 4
        radius: Math.round(width / 2)
        color: faceImg.status === Image.Ready ? Colours.palette.m3surfaceContainerHigh : Colours.palette.m3primary

        Image {
            id: faceImg
            anchors.fill: parent
            source: "file://" + Paths.home + "/.face"
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }

        Image {
            anchors.centerIn: parent
            visible: faceImg.status !== Image.Ready
            source: "file://" + Quickshell.shellPath("assets/logo.svg")
            width: Math.max(24, parent.width - 20)
            height: width
            sourceSize.width: Math.round(width * ((QsWindow.window as QsWindow)?.devicePixelRatio ?? 1))
            sourceSize.height: Math.round(width * ((QsWindow.window as QsWindow)?.devicePixelRatio ?? 1))
            fillMode: Image.PreserveAspectFit
            smooth: true
        }
    }
}
