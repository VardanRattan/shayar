pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Shayar.Config
import qs.components
import qs.modules.bar.popouts as BarPopouts
import qs.modules.sidebar as Sidebar
import qs.modules.utilities.cards
import qs.services

Item {
    id: root

    required property var props
    required property Sidebar.Props notifProps
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property matrix4x4 deformMatrix

    readonly property int enabledCards: (idleInhibit.active ? 1 : 0) + (record.active ? 1 : 0) + (toggles.active ? 1 : 0) + (notifsCard.visible ? 1 : 0)
    readonly property real nonAnimHeight: ((idleInhibit.item as IdleInhibit)?.nonAnimHeight ?? 0) + ((record.item as Record)?.nonAnimHeight ?? 0) + ((toggles.item as Toggles)?.implicitHeight ?? 0) + (notifsCard.visible ? notifsCard.implicitHeight : 0) + layout.spacing * Math.max(0, enabledCards - 1)

    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: Tokens.spacing.small

        Loader {
            id: toggles

            Layout.fillWidth: true
            active: Config.utilities.cards.quickToggles
            visible: active

            sourceComponent: Toggles {
                objectName: "utilitiesQuickToggles"

                screenState: root.screenState
                popouts: root.popouts
            }
        }

        Loader {
            id: idleInhibit

            Layout.fillWidth: true
            active: Config.utilities.cards.keepAwake
            visible: active

            sourceComponent: IdleInhibit {
                objectName: "utilitiesKeepAwake"
            }
        }

        Loader {
            id: record

            Layout.fillWidth: true
            active: Config.utilities.cards.recorder
            visible: active
            z: 1

            sourceComponent: Record {
                objectName: "utilitiesScreenRecorder"

                props: root.props
                screenState: root.screenState
            }
        }

        // Merged Notifications panel sitting directly below Recorder inside the right-side drawer.
        PanelSurface {
            id: notifsCard

            readonly property bool hasNotifs: Notifs.notClosed.length > 0

            Layout.fillWidth: true
            visible: !root.screenState.sidebar
            implicitHeight: hasNotifs ? 290 : 230
            clip: true

            Sidebar.NotifDock {
                objectName: "utilitiesNotifications"
                anchors.margins: notifsCard.inset
                props: root.notifProps
                screenState: root.screenState
            }
        }
    }

    RecordingDeleteModal {
        props: root.props
        deformMatrix: root.deformMatrix
    }
}
