pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Shayar.Config
import Shayar.I18n
import qs.components
import qs.components.containers
import qs.components.controls
import qs.components.effects
import qs.services
import qs.utils

Item {
    id: root

    required property Props props
    required property ScreenState screenState
    readonly property int notifCount: Notifs.notClosed.length

    anchors.fill: parent

    Component.onCompleted: Notifs.list.forEach(n => n.popup = false)

    RowLayout {
        id: title

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Tokens.spacing.small

        PanelHeading {
            Layout.fillWidth: true
            title: Tr.tr("Notifications")
            icon: "notifications"
        }

        StyledRect {
            visible: root.notifCount > 0
            implicitWidth: count.implicitWidth + Tokens.padding.medium * 2
            implicitHeight: count.implicitHeight + Tokens.padding.extraSmall * 2
            radius: Tokens.rounding.full
            color: Colours.palette.m3primaryContainer

            StyledText {
                id: count
                anchors.centerIn: parent
                text: root.notifCount
                color: Colours.palette.m3onPrimaryContainer
                font: Tokens.font.label.large
            }
        }

        IconButton {
            visible: root.notifCount > 0
            type: IconButton.Tonal
            icon: "clear_all"
            Accessible.name: Tr.tr("Clear all notifications")
            onClicked: clearTimer.start()
        }
    }

    ClipRect {
        id: clipRect

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: title.bottom
        anchors.bottom: parent.bottom
        anchors.topMargin: Tokens.spacing.large

        radius: Tokens.rounding.medium
        color: "transparent"

        Loader {
            asynchronous: true
            anchors.centerIn: parent
            active: opacity > 0
            opacity: root.notifCount > 0 ? 0 : 1

            sourceComponent: ColumnLayout {
                spacing: Tokens.spacing.medium

                Image {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: Math.min(64, Math.max(40, Math.round(clipRect.height * 0.48)))
                    Layout.preferredHeight: Layout.preferredWidth
                    asynchronous: true
                    source: "file://" + Quickshell.shellPath("assets/logo.svg")
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: Math.round(Layout.preferredWidth * ((QsWindow.window as QsWindow)?.devicePixelRatio ?? 1))
                    sourceSize.height: Math.round(Layout.preferredWidth * ((QsWindow.window as QsWindow)?.devicePixelRatio ?? 1))
                    opacity: 0.72

                    layer.enabled: true
                    layer.effect: Colouriser {
                        colorizationColor: Colours.palette.m3outlineVariant
                        brightness: 1
                    }
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 2

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Tr.tr("All up to date")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.title.medium
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Tr.tr("Quiet for now")
                        color: Colours.palette.m3outlineVariant
                        font: Tokens.font.mono.small
                    }
                }
            }

            Behavior on opacity {
                Anim {
                    type: Anim.StandardExtraLarge
                }
            }
        }

        StyledFlickable {
            id: view

            anchors.fill: parent

            flickableDirection: Flickable.VerticalFlick
            contentWidth: width
            contentHeight: notifList.implicitHeight

            StyledScrollBar.vertical: StyledScrollBar {
                flickable: view
            }

            NotifDockList {
                id: notifList

                props: root.props
                screenState: root.screenState
                container: view
            }
        }
    }

    Timer {
        id: clearTimer

        repeat: true
        triggeredOnStart: true
        interval: Math.max(15, Math.min(80, 69.8 - 12.3 * Math.log(Notifs.notClosed.length)))
        onTriggered: {
            const first = Notifs.notClosed[0];
            if (!first) {
                stop();
                return;
            }

            const appName = first.appName;
            let cleared = 0;
            for (const n of (Notifs.groups.get(appName)?.active ?? []).slice()) {
                n.close();
                cleared++;
                if (cleared > 30) {
                    interval = 5;
                    return;
                }
            }
        }
    }
}
