import QtQuick
import QtQuick.Layouts
import Quickshell
import Shayar.Config
import qs.components
import qs.components.filedialog
import qs.services
import qs.modules.dashboard.dash

GridLayout {
    id: root

    required property ScreenState screenState
    required property FileDialog facePicker

    // Solid elevated inner tiles inside the translucent glassy outer drawer slab.
    rowSpacing: Tokens.spacing.small
    columnSpacing: Tokens.spacing.small

    readonly property real availableWidth: screenState.modelData.width
        - Tokens.sizes.bar.innerWidth - Tokens.padding.extraLarge * 4
    readonly property real baseWidth: clock.implicitWidth + calendar.implicitWidth + columnSpacing
    readonly property bool showResources: availableWidth >= baseWidth + resources.implicitWidth + columnSpacing
    readonly property bool showMedia: showResources && availableWidth >= baseWidth + resources.implicitWidth
        + Tokens.sizes.dashboard.mediaWidth + columnSpacing * 2

    PanelSurface {
        Layout.row: 0
        Layout.column: 0
        Layout.columnSpan: root.showResources ? 3 : 2
        Layout.fillWidth: true
        Layout.preferredHeight: account.implicitHeight + Tokens.padding.large * 2

        User {
            id: account
            screenState: root.screenState
            facePicker: root.facePicker
        }
    }

    PanelSurface {
        Layout.row: 1
        Layout.column: 0
        Layout.preferredWidth: clock.implicitWidth
        Layout.fillHeight: true

        DateTime { id: clock }
    }

    PanelSurface {
        Layout.row: 1
        Layout.column: 1
        Layout.preferredWidth: calendar.implicitWidth
        Layout.preferredHeight: calendar.implicitHeight

        Calendar {
            id: calendar
            screenState: root.screenState
        }
    }

    PanelSurface {
        visible: root.showResources
        Layout.row: 1
        Layout.column: 2
        Layout.preferredWidth: resources.implicitWidth
        Layout.fillHeight: true

        Resources { id: resources }
    }

    PanelSurface {
        visible: root.showMedia
        Layout.row: 0
        Layout.column: 3
        Layout.rowSpan: 2
        Layout.preferredWidth: Tokens.sizes.dashboard.mediaWidth
        Layout.fillHeight: true

        Loader {
            anchors.fill: parent
            active: root.showMedia
            sourceComponent: Media {}
        }
    }
}
