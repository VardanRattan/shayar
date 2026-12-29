pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Shayar.Config
import qs.components
import qs.utils
import qs.services
import qs.modules.bar.popouts as BarPopouts

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property bool fullscreen

    readonly property bool disabled: !screen || Strings.testRegexList(Config.bar.excludedScreens, screen.name)

    readonly property int clampedWidth: Math.max(Config.border.minThickness, implicitWidth)
    readonly property int padding: Math.max(Tokens.padding.small, Config.border.thickness)
    readonly property int contentWidth: Tokens.sizes.bar.innerWidth + padding * 2
    readonly property int exclusiveZone: !disabled && (Config.bar.persistent || screenState.bar) ? contentWidth : Config.border.thickness
    readonly property bool shouldBeVisible: !fullscreen && !disabled && (Config.bar.persistent || screenState.bar || isHovered)
    readonly property bool isActiveMonitor: {
        const monitor = Hypr.monitorFor(screen);
        const activeMonitor = Hypr.focusedMonitor ?? Hypr.monitors.values[0] ?? null;
        return !activeMonitor || monitor === activeMonitor;
    }
    property bool isHovered

    function closeTray(): void {
        (content.item as Bar)?.closeTray();
    }

    function checkPopout(y: real): void {
        (content.item as Bar)?.checkPopout(y);
    }

    function handleWheel(y: real, angleDelta: point): void {
        (content.item as Bar)?.handleWheel(y, angleDelta);
    }

    clip: true
    visible: width > Config.border.thickness
    implicitWidth: fullscreen ? 0 : Config.border.thickness

    states: State {
        name: "visible"
        when: root.shouldBeVisible

        PropertyChanges {
            root.implicitWidth: root.contentWidth
        }
    }

    transitions: [
        Transition {
            from: ""
            to: "visible"

            Anim {
                target: root
                property: "implicitWidth"
            }
        },
        Transition {
            from: "visible"
            to: ""

            Anim {
                target: root
                property: "implicitWidth"
                type: Anim.Emphasized
            }
        }
    ]

    Loader {
        id: content

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right

        active: root.shouldBeVisible

        sourceComponent: Bar {
            width: root.contentWidth
            screen: root.screen
            screenState: root.screenState
            popouts: root.popouts
            fullscreen: root.fullscreen
            quiet: !root.isActiveMonitor
        }
    }

    // Soft inset vertical guide (stops short of the top/bottom concave frame fillets).
    StyledRect {
        visible: root.shouldBeVisible
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: 30
        anchors.bottomMargin: 30
        width: 1
        color: Qt.alpha(Colours.palette.m3outlineVariant, 0.18)
    }

    // Sharp midpoint hairline marking volume (top) vs brightness (bottom) scroll zones.
    StyledRect {
        readonly property bool show: root.shouldBeVisible && root.isActiveMonitor
            && (Config.bar.scrollActions.volume || Config.bar.scrollActions.brightness)
        visible: show
        anchors.right: parent.right
        anchors.rightMargin: Math.round((root.contentWidth - width) / 2)
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 1
        color: Qt.alpha(Colours.palette.m3outlineVariant, 0.45)
    }

    // Transient razor-slim datum gauge shown directly on the rail seam while scrolling.
    StyledRect {
        readonly property string scrollKind: (content.item as Bar)?.scrollKind ?? ""
        readonly property real scrollValue: (content.item as Bar)?.scrollValue ?? 0

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: Math.min(140, Math.round(root.height * 0.18))
        radius: 0
        color: Qt.alpha(Colours.palette.m3outlineVariant, 0.25)
        opacity: root.isActiveMonitor && scrollKind ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            Anim {
                type: Anim.FastEffects
            }
        }

        StyledRect {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Math.max(3, Math.round(parent.height * parent.scrollValue))
            radius: 0
            color: parent.scrollKind === "volume" ? Colours.palette.m3primary : Colours.palette.m3tertiary

            Behavior on height {
                Anim {
                    type: Anim.FastSpatial
                }
            }
        }
    }
}
