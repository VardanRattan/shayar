pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Shayar.Blobs
import Shayar.Config
import Shayar.State
import qs.components
import qs.components.containers
import qs.services
import qs.modules.bar

StyledWindow {
    id: root

    readonly property alias bar: bar
    readonly property alias interactionWrapper: interactions

    // Quickshell can remove the screen's state before destroying its window.
    // Keep teardown local so bindings cannot act on a surviving output.
    readonly property ScreenState detachedState: ScreenState { modelData: null }
    readonly property ScreenState screenState: ShellState.forScreen(screen) ?? detachedState

    readonly property HyprlandMonitor monitor: Hypr.monitorFor(screen)
    readonly property HyprlandWorkspace specialWs: Hypr.specialWorkspaceFor(monitor)
    readonly property bool hasFullscreenOnNormalWs: Hypr.hasFullscreenWindowOnWs(monitor?.activeWorkspace)
    readonly property bool hasFullscreen: Hypr.hasFullscreenWindow(monitor)

    property real fsTransitionProg: hasFullscreen ? 1 : 0
    readonly property real sdfBorderOffset: 2 * fsTransitionProg // SDFs joins are not exact, so offset by 2px to ensure nothing shows
    readonly property real borderThickness: 0
    readonly property real roundingScale: 0
    readonly property real shadowOpacity: 0
    readonly property real borderLayoutThickness: 0

    property color surfaceColour: Colours.tPalette.m3surface

    readonly property int dragMaskPadding: {
        if (focusGrab.active || panels.popouts.isDetached)
            return 0;

        if (specialWs || monitor?.activeWorkspace?.toplevels.values.length > 0)
            return 0;

        const thresholds = [];
        for (const panel of ["dashboard", "launcher", "session", "sidebar"])
            if (contentItem.Config[panel].enabled)
                thresholds.push(contentItem.Config[panel].dragThreshold);
        return Math.max(...thresholds);
    }

    onHasFullscreenChanged: {
        screenState.launcher = false;
        screenState.session = false;
        screenState.dashboard = false;
        panels.popouts.close();
    }

    name: "drawers"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: (fsTransitionProg > 0 && contentItem.Config.general.showOverFullscreen) || (specialWs && hasFullscreenOnNormalWs) ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: screenState.launcher || screenState.session ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    mask: hasFullscreen ? emptyRegion : regions

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    Behavior on fsTransitionProg {
        Anim {}
    }

    Behavior on surfaceColour {
        CAnim {}
    }

    Region {
        id: emptyRegion

        x: panels.notifications.x + bar.implicitWidth
        y: panels.notifications.y + root.borderThickness
        width: panels.notifications.width
        height: panels.notifications.height

        Region {
            x: root.width - width
            y: panels.osdWrapper.y + root.borderThickness
            width: panels.osdWrapper.width * (1 - panels.osd.offsetScale) + root.borderThickness
            height: panels.osd.height
        }
    }

    Regions {
        id: regions

        bar: bar
        panels: panels
        win: root
    }

    HyprlandFocusGrab {
        id: focusGrab

        active: {
            const s = root.screenState;
            const conf = root.contentItem.Config;
            if ((s.launcher && conf.launcher.enabled) || (s.session && conf.session.enabled) || (s.sidebar && conf.sidebar.enabled))
                return true;
            if (!conf.dashboard.showOnHover && s.dashboard && conf.dashboard.enabled)
                return true;
            if (panels.popouts.currentName.startsWith("traymenu") && (panels.popouts.current as StackView)?.depth > 1)
                return true;
            return false;
        }
        windows: [root]
        onCleared: {
            root.screenState.launcher = false;
            root.screenState.session = false;
            root.screenState.sidebar = false;
            root.screenState.dashboard = false;
            panels.popouts.hasCurrent = false;
            bar.closeTray();
        }
    }

    StyledRect {
        anchors.fill: parent
        opacity: (root.screenState.session && Config.session.enabled) || panels.popouts.detachedMode !== "" ? 0.5 : 0
        color: Colours.palette.m3scrim

        Behavior on opacity {
            Anim {
                type: Anim.SlowEffects
            }
        }
    }

    // Continuous-ruled architectural slabs: replaces the fused SDF cutout bezel.
    Item {
        anchors.fill: parent
        opacity: root.surfaceColour.a

        // Left index rail background slab (hidden in fullscreen).
        Rectangle {
            visible: bar.shouldBeVisible
            x: 0
            y: 0
            width: bar.implicitWidth
            height: parent.height
            color: root.surfaceColour
        }

        // Subtle matching thin frame emerging from the left rail around the screen edges.
        Rectangle {
            visible: bar.shouldBeVisible
            x: bar.implicitWidth
            y: 0
            width: parent.width - bar.implicitWidth
            height: 10
            color: root.surfaceColour
        }

        Rectangle {
            visible: bar.shouldBeVisible
            x: bar.implicitWidth
            y: parent.height - 10
            width: parent.width - bar.implicitWidth
            height: 10
            color: root.surfaceColour
        }

        Rectangle {
            visible: bar.shouldBeVisible
            x: parent.width - 10
            y: 10
            width: 10
            height: parent.height - 20
            color: root.surfaceColour
        }

        // Smooth concave fillets joining the left rail and 10px outer frame seamlessly.
        FrameCorner {
            visible: bar.shouldBeVisible
            x: bar.implicitWidth
            y: 10
            rotation: 0
            fillColour: root.surfaceColour
        }

        FrameCorner {
            visible: bar.shouldBeVisible
            x: bar.implicitWidth
            y: parent.height - 10 - size
            rotation: 270
            fillColour: root.surfaceColour
        }

        FrameCorner {
            visible: bar.shouldBeVisible
            x: parent.width - 10 - size
            y: 10
            rotation: 90
            fillColour: root.surfaceColour
        }

        FrameCorner {
            visible: bar.shouldBeVisible
            x: parent.width - 10 - size
            y: parent.height - 10 - size
            rotation: 180
            fillColour: root.surfaceColour
        }

        PanelBg {
            id: dashBg
            panel: panels.dashboard
            visible: panels.dashboard.visible && panels.dashboard.height > 2
        }

        PanelBg {
            id: launcherBg
            panel: panels.launcher
            visible: panels.launcher.visible && panels.launcher.height > 2
        }

        PanelBg {
            id: sessionBg
            panel: panels.sessionWrapper
            x: panels.sessionWrapper.x + panels.session.x + bar.implicitWidth
            implicitWidth: panels.session.width
            radius: 16
            topRightRadius: 20
            bottomRightRadius: 20
            visible: panels.session.visible && panels.sessionWrapper.width > 2
        }

        PanelBg {
            id: sidebarBg
            color: "transparent"
            panel: panels.sidebar
            y: panel.y + root.borderThickness + Tokens.rounding.large
            height: Math.max(0, panel.height - Tokens.rounding.large * 2)
            x: root.width - width
            radius: 16
            topRightRadius: 0
            bottomRightRadius: 0
            border.width: 0
            visible: panels.sidebar.visible && panels.sidebar.width > 2
        }

        // True concave inverted fillets curving smoothly into the right screen edge.
        InvertedRightCorner {
            visible: sidebarBg.visible && panels.sidebar.offsetScale < 0.5 && sidebarBg.y >= size
            x: root.width - width
            y: sidebarBg.y - height
            size: Tokens.rounding.large
            flipY: false
            fillColour: sidebarBg.color
        }

        InvertedRightCorner {
            visible: sidebarBg.visible && panels.sidebar.offsetScale < 0.5
            x: root.width - width
            y: sidebarBg.y + sidebarBg.height
            size: Tokens.rounding.large
            flipY: true
            fillColour: sidebarBg.color
        }

        InvertedRightCorner {
            visible: utilsBg.visible && !sidebarBg.visible && panels.utilities.offsetScale < 0.5 && utilsBg.y >= size
            x: root.width - width
            y: utilsBg.y - height
            size: Tokens.rounding.large
            flipY: false
            fillColour: utilsBg.color
        }

        PanelBg {
            id: osdBg
            panel: panels.osdWrapper
            x: panels.osdWrapper.x + panels.osd.x + bar.implicitWidth
            implicitWidth: panels.osd.width
            visible: panels.osd.visible && panels.osdWrapper.width > 2
        }

        PanelBg {
            id: notifsBg
            panel: panels.notifications
            visible: panels.notifications.visible && panels.notifications.height > 2 && panels.notifications.width > 2
        }

        PanelBg {
            id: utilsBg
            panel: panels.utilities
            x: root.width - width
            radius: 16
            topRightRadius: 0
            bottomRightRadius: 0
            border.width: 0
            visible: panels.utilities.visible && panels.utilities.height > 2
        }

        PanelBg {
            id: popoutBg
            panel: panels.popoutsWrapper
            visible: panels.popoutsWrapper.width > 2 && panels.popoutsWrapper.height > 2
        }
    }

    Interactions {
        id: interactions

        screen: root.screen
        popouts: panels.popouts
        screenState: root.screenState
        panels: panels
        bar: bar
        borderThickness: root.borderLayoutThickness
        fullscreen: root.hasFullscreen

        Panels {
            id: panels

            screen: root.screen
            screenState: root.screenState
            bar: bar
            borderThickness: root.borderThickness

            utilities.horizontalStretch: (sidebarBg.rawDeformMatrix.m11 - 1) / 2 + 1
            utilities.deformMatrix: utilsBg.rawDeformMatrix

            dashboard.transform: Matrix4x4 {
                matrix: dashBg.deformMatrix
            }
            launcher.transform: Matrix4x4 {
                matrix: launcherBg.deformMatrix
            }
            session.transform: Matrix4x4 {
                matrix: sessionBg.deformMatrix
            }
            sidebar.transform: Matrix4x4 {
                matrix: sidebarBg.deformMatrix
            }
            osd.transform: Matrix4x4 {
                matrix: osdBg.deformMatrix
            }
            notifications.transform: Matrix4x4 {
                matrix: notifsBg.deformMatrix
            }
            utilities.transform: Matrix4x4 {
                matrix: utilsBg.deformMatrix
            }
            popouts.transform: Matrix4x4 {
                matrix: popoutBg.deformMatrix
            }
        }

        BarWrapper {
            id: bar

            anchors.top: parent.top
            anchors.bottom: parent.bottom

            screen: root.screen
            screenState: root.screenState
            popouts: panels.popouts

            fullscreen: root.hasFullscreen
        }
    }

    Loader {
        anchors.fill: parent
        active: false

        sourceComponent: ScreenCorners {
            radius: 0
        }
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "rootWindow"
        component: root
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "interactionWrapper"
        component: interactions
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "bar"
        component: bar
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "panels"
        component: panels
    }

    component PanelBg: Rectangle {
        required property Item panel
        property real deformAmount: 0
        readonly property matrix4x4 rawDeformMatrix: Qt.matrix4x4()
        readonly property matrix4x4 deformMatrix: Qt.matrix4x4()

        x: panel.x + bar.implicitWidth
        y: panel.y + root.borderThickness
        width: panel.width
        height: panel.height
        implicitWidth: panel.width
        implicitHeight: panel.height
        radius: 14
        color: Qt.alpha(root.surfaceColour, 0.78)
        border.width: 1
        border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.34)
    }

    component InvertedRightCorner: Shape {
        property real size: 18
        property bool flipY: false
        property color fillColour: Qt.alpha(root.surfaceColour, 0.78)

        implicitWidth: size
        implicitHeight: size
        width: size
        height: size
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: fillColour
            startX: size
            startY: flipY ? size : 0

            PathLine { x: size; y: flipY ? 0 : size }
            PathLine { x: 0; y: flipY ? 0 : size }
            PathArc {
                x: size
                y: flipY ? size : 0
                radiusX: size
                radiusY: size
                direction: flipY ? PathArc.Clockwise : PathArc.Counterclockwise
            }
        }
    }

    component FrameCorner: Shape {
        property real size: 16
        property color fillColour: root.surfaceColour

        implicitWidth: size
        implicitHeight: size
        width: size
        height: size
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: fillColour
            startX: 0
            startY: 0

            PathLine { x: size; y: 0 }
            PathArc {
                x: 0
                y: size
                radiusX: size
                radiusY: size
                direction: PathArc.Counterclockwise
            }
            PathLine { x: 0; y: 0 }
        }
    }
}
