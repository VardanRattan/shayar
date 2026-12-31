pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import Shayar
import Shayar.Config
import Shayar.I18n
import Shayar.Services
import qs.components
import qs.components.controls
import qs.services
import qs.utils

ColumnLayout {
    id: root

    required property ScreenState screenState
    property bool confirmHibernate
    onVisibleChanged: confirmHibernate = false

    spacing: Tokens.spacing.small

    readonly property int pad: Tokens.padding.medium

    Item {
        Layout.preferredHeight: root.pad - root.spacing
    }

    SessionTile {
        id: logout

        Layout.alignment: Qt.AlignHCenter
        Layout.leftMargin: root.pad
        Layout.rightMargin: root.pad
        label: Tr.tr("Log out")
        icon: Config.session.icons.logout
        command: Config.session.commands.logout

        KeyNavigation.down: shutdown

        Component.onCompleted: forceActiveFocus()

        Connections {
            function onLauncherChanged(): void {
                if (!root.screenState.launcher)
                    logout.forceActiveFocus();
            }

            target: root.screenState
        }
    }

    SessionTile {
        id: shutdown

        Layout.alignment: Qt.AlignHCenter
        Layout.leftMargin: root.pad
        Layout.rightMargin: root.pad
        label: Tr.tr("Power")
        destructive: true
        icon: Config.session.icons.shutdown
        command: Config.session.commands.shutdown

        KeyNavigation.up: logout
        KeyNavigation.down: hibernate
    }

    // Bespoke Shayar poet-owl mascot (crisp vector SVG, gentle idle bob on AC).
    Item {
        id: mascotSlot

        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Tokens.spacing.extraSmall
        Layout.bottomMargin: Tokens.spacing.extraSmall
        implicitWidth: Tokens.sizes.session.button + 12
        implicitHeight: Tokens.sizes.session.button + 12

        visible: Config.paths.sessionGif.trim() !== ""

        Loader {
            id: mascotLoader
            anchors.centerIn: parent
            width: parent.width
            height: parent.height
            active: Config.paths.sessionGif.trim() !== ""

            property real bobOffset: 0

            transform: Translate {
                y: mascotLoader.bobOffset
            }

            SequentialAnimation on bobOffset {
                running: mascotLoader.active && root.visible && !UPower.onBattery
                loops: Animation.Infinite

                NumberAnimation {
                    to: -3
                    duration: 1800
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: 0
                    duration: 1800
                    easing.type: Easing.InOutSine
                }
            }

            sourceComponent: Config.paths.sessionGif.toLowerCase().endsWith(".gif")
                ? gifMascot
                : svgMascot
        }

        Component {
            id: svgMascot

            Image {
                source: Paths.absolutePath(Config.paths.sessionGif)
                sourceSize.width: Math.round((Tokens.sizes.session.button + 12) * ((QsWindow.window as QsWindow)?.devicePixelRatio ?? 1))
                sourceSize.height: Math.round((Tokens.sizes.session.button + 12) * ((QsWindow.window as QsWindow)?.devicePixelRatio ?? 1))
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
        }

        Component {
            id: gifMascot

            AnimatedImage {
                source: Paths.absolutePath(Config.paths.sessionGif)
                playing: root.visible
                asynchronous: true
                speed: Config.general.sessionGifSpeed
                fillMode: Image.PreserveAspectFit
            }
        }
    }

    SessionTile {
        id: hibernate

        Layout.alignment: Qt.AlignHCenter
        Layout.leftMargin: root.pad
        Layout.rightMargin: root.pad
        label: root.confirmHibernate ? Tr.tr("Confirm?") : Tr.tr("Hibernate")
        icon: root.confirmHibernate ? "check" : Config.session.icons.hibernate
        onActiveFocusChanged: if (!activeFocus) root.confirmHibernate = false
        command: Config.session.commands.hibernate

        KeyNavigation.up: shutdown
        KeyNavigation.down: reboot
    }

    SessionTile {
        id: reboot

        Layout.alignment: Qt.AlignHCenter
        Layout.leftMargin: root.pad
        Layout.rightMargin: root.pad
        label: Tr.tr("Restart")
        icon: Config.session.icons.reboot
        command: Config.session.commands.reboot

        KeyNavigation.up: hibernate
    }

    Item {
        Layout.preferredHeight: root.pad - root.spacing
    }

    component SessionTile: Column {
        id: tile

        required property string icon
        required property string label
        required property list<string> command
        property bool destructive: false

        Accessible.name: label
        Accessible.role: Accessible.Button

        function exec(): void {
            if (tile === hibernate && !root.confirmHibernate) {
                root.confirmHibernate = true;
                forceActiveFocus();
                return;
            }
            root.confirmHibernate = false;
            if (!SessionManager.exec(command))
                Quickshell.execDetached(command);
        }

        spacing: 4
        focus: true

        IconButton {
            id: btn

            anchors.horizontalCenter: parent.horizontalCenter
            implicitWidth: Tokens.sizes.session.button
            implicitHeight: Tokens.sizes.session.button - 8

            icon: tile.icon
            font: Tokens.font.icon.builders.large.scale(1.15).build()
            focusPolicy: Qt.NoFocus

            inactiveColour: tile.activeFocus
                ? (tile.destructive ? Colours.palette.m3errorContainer : Colours.palette.m3secondaryContainer)
                : Colours.tPalette.m3surfaceContainerHigh
            inactiveOnColour: tile.activeFocus
                ? (tile.destructive ? Colours.palette.m3onErrorContainer : Colours.palette.m3onSecondaryContainer)
                : Colours.palette.m3onSurface
            border.width: tile.activeFocus ? 2 : 1
            border.color: tile.activeFocus
                ? (tile.destructive
                    ? PanelTokens.color("destructive", Colours.palette, Colours.tPalette)
                    : PanelTokens.color("focus", Colours.palette, Colours.tPalette))
                : Qt.alpha(PanelTokens.color("hairline", Colours.palette, Colours.tPalette), PanelTokens.values.separator_alpha ?? 0.12)
            radius: 12

            onClicked: tile.exec()
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.label
            font: Tokens.font.mono.builders.small.scale(0.84).build()
            color: tile.activeFocus
                ? (tile.destructive
                    ? PanelTokens.color("destructive", Colours.palette, Colours.tPalette)
                    : PanelTokens.color("focus", Colours.palette, Colours.tPalette))
                : Colours.palette.m3onSurfaceVariant
        }

        Keys.onEnterPressed: exec()
        Keys.onReturnPressed: exec()
        Keys.onEscapePressed: {
            if (root.confirmHibernate)
                root.confirmHibernate = false;
            else
                root.screenState.session = false;
        }
        Keys.onPressed: event => {
            if (!Config.session.vimKeybinds)
                return;

            if (event.modifiers & Qt.ControlModifier) {
                if ((event.key === Qt.Key_J || event.key === Qt.Key_N) && KeyNavigation.down) {
                    KeyNavigation.down.focus = true;
                    event.accepted = true;
                } else if ((event.key === Qt.Key_K || event.key === Qt.Key_P) && KeyNavigation.up) {
                    KeyNavigation.up.focus = true;
                    event.accepted = true;
                }
            } else if (event.key === Qt.Key_Tab && KeyNavigation.down) {
                KeyNavigation.down.focus = true;
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                if (KeyNavigation.up) {
                    KeyNavigation.up.focus = true;
                    event.accepted = true;
                }
            }
        }
    }
}
