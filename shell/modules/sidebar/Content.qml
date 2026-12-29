pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import Shayar.Config
import qs.components
import qs.services

Item {
    id: root
    required property Props props
    required property ScreenState screenState
    readonly property real inset: Tokens.padding.large
    readonly property real curve: Math.min(Tokens.rounding.extraLarge, width / 4, height / 4)

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 0
            fillColor: Colours.palette.m3surfaceContainer
            startX: root.curve
            startY: 0
            PathLine { x: root.width - root.curve; y: 0 }
            PathArc { x: root.width; y: root.curve; radiusX: root.curve; radiusY: root.curve; direction: PathArc.Counterclockwise }
            PathLine { x: root.width; y: root.height - root.curve }
            PathArc { x: root.width - root.curve; y: root.height; radiusX: root.curve; radiusY: root.curve; direction: PathArc.Counterclockwise }
            PathLine { x: root.curve; y: root.height }
            PathQuad { x: 0; y: root.height - root.curve; controlX: 0; controlY: root.height }
            PathLine { x: 0; y: root.curve }
            PathQuad { x: root.curve; y: 0; controlX: 0; controlY: 0 }
        }
    }
    NotifDock {
        objectName: "sidebarNotifications"
        anchors.margins: root.inset
        props: root.props
        screenState: root.screenState
    }
}
