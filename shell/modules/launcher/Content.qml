pragma ComponentBehavior: Bound

import QtQuick
import Shayar
import Shayar.Config
import Shayar.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.launcher.services

Item {
    id: root

    required property ScreenState screenState
    required property var panels
    required property real maxHeight

    readonly property int padding: Tokens.padding.large
    readonly property int rounding: Tokens.rounding.extraLarge

    implicitWidth: listWrapper.width + padding * 2
    implicitHeight: search.height + keyHints.implicitHeight + Tokens.spacing.extraSmall + listWrapper.height + padding + keyHints.anchors.bottomMargin

    Item {
        id: listWrapper

        implicitWidth: list.width
        implicitHeight: list.height + root.padding

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: search.top
        anchors.bottomMargin: root.padding

        ContentList {
            id: list

            content: root
            screenState: root.screenState
            panels: root.panels
            maxHeight: root.maxHeight - search.implicitHeight - root.padding * 3
            search: search
            padding: root.padding
            rounding: root.rounding
        }
    }

    SearchBar {
        id: search

        objectName: "launcherSearch"

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: keyHints.top
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        anchors.bottomMargin: Tokens.spacing.extraSmall

        topPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)
        bottomPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)

        placeholderText: Tr.tr("Search apps, settings and quick links")

        onAccepted: {
            const currentItem = list.currentList?.currentItem;
            if (currentItem) {
                if (list.showWallpapers) {
                    Wallpapers.setWallpaper(currentItem.modelData.path);
                    root.screenState.launcher = false;
                } else if (["calc", "apps", "windows"].includes(list.currentList.displayState)) {
                    currentItem.onClicked();
                } else if (text.startsWith(GlobalConfig.launcher.actionPrefix)) {
                    currentItem.modelData.onClicked(list.currentList);
                } else {
                    currentItem.onClicked();
                }
            }
        }

        Keys.onLeftPressed: event => {
            event.accepted = list.showWallpapers;
            if (event.accepted)
                list.currentList?.step(-1);
        }
        Keys.onRightPressed: event => {
            event.accepted = list.showWallpapers;
            if (event.accepted)
                list.currentList?.step(1);
        }
        Keys.onUpPressed: list.showWallpapers ? list.currentList?.step(-1) : list.currentList?.decrementCurrentIndex()
        Keys.onDownPressed: list.showWallpapers ? list.currentList?.step(1) : list.currentList?.incrementCurrentIndex()

        Keys.onEscapePressed: root.screenState.launcher = false

        Keys.onPressed: event => {
            if (!GlobalConfig.launcher.vimKeybinds)
                return;

            if (event.modifiers & Qt.ControlModifier) {
                if (event.key === Qt.Key_J || event.key === Qt.Key_N) {
                    list.showWallpapers ? list.currentList?.step(1) : list.currentList?.incrementCurrentIndex();
                    event.accepted = true;
                } else if (event.key === Qt.Key_K || event.key === Qt.Key_P) {
                    list.showWallpapers ? list.currentList?.step(-1) : list.currentList?.decrementCurrentIndex();
                    event.accepted = true;
                }
            } else if (event.key === Qt.Key_Tab) {
                list.showWallpapers ? list.currentList?.step(1) : list.currentList?.incrementCurrentIndex();
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                list.showWallpapers ? list.currentList?.step(-1) : list.currentList?.decrementCurrentIndex();
                event.accepted = true;
            }
        }

        function applyRequest(): void {
            if (!root.screenState.launcherRequest)
                return;
            text = root.screenState.launcherRequest;
            root.screenState.launcherRequest = "";
            forceActiveFocus();
        }

        Component.onCompleted: {
            applyRequest();
            forceActiveFocus();
        }

        Connections {
            function onLauncherRequestChanged(): void {
                search.applyRequest();
            }

            function onLauncherChanged(): void {
                if (!root.screenState.launcher)
                    search.text = "";
            }

            function onSessionChanged(): void {
                if (!root.screenState.session)
                    search.forceActiveFocus();
            }

            target: root.screenState
        }
    }

    StyledText {
        id: keyHints

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Tokens.padding.medium
        text: list.showWallpapers
            ? Tr.tr("← → apply live  ·  ↵ sync  ·  Esc keep")
            : Tr.tr("↵ open  ·  ⇥ next  ·  > commands  ·  Esc close")
        font: Tokens.font.mono.builders.small.scale(0.85).build()
        color: Colours.palette.m3onSurfaceVariant
        opacity: 0.72
    }
}
