import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Shayar.Config
import qs.components
import qs.components.controls
import qs.services

PanelWindow {
    id: root

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    screen: Screens.screens.find(s => s.name === Hypr.focusedMonitor?.name) ?? null

    required property string path
    property bool busy

    function copyCapture(): void {
        if (busy)
            return;
        busy = true;
        action.exec(["sh", "-c", "wl-copy --type image/png < \"$1\"", "_", root.path]);
    }

    function saveCapture(): void {
        if (busy)
            return;
        busy = true;
        action.exec(["shayar-screenshot", "--save-png", root.path]);
    }

    function editCapture(): void {
        if (busy)
            return;
        busy = true;
        action.exec(["swappy", "-f", root.path]);
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    onVisibleChanged: if (!visible && !busy) destroy()
    Component.onDestruction: Quickshell.execDetached(["rm", "-f", "--", path])

    Process {
        id: action
        onExited: code => {
            root.busy = false;
            if (code === 0 || !root.visible)
                root.destroy();
            else
                error.visible = true;
        }
    }

    // Dim backdrop so the screenshot card reads clearly over any window.
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Colours.palette.m3scrim, 0.58)

        MouseArea {
            anchors.fill: parent
            enabled: !root.busy
            onClicked: root.destroy()
        }
    }

    PanelSurface {
        id: panel

        anchors.centerIn: parent
        emphasized: true
        color: Colours.palette.m3surfaceContainerHigh
        implicitWidth: Math.min(root.width - Tokens.padding.extraLarge * 2, Math.max(460, layout.implicitWidth + inset * 2))
        implicitHeight: Math.min(root.height - Tokens.padding.extraLarge * 2, layout.implicitHeight + inset * 2)

        // Prevent backdrop clicks from leaking through the card.
        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: layout

            anchors.fill: parent
            anchors.margins: panel.inset
            spacing: Tokens.spacing.medium
            enabled: !root.busy
            focus: true

            Keys.onEscapePressed: root.destroy()
            Keys.onPressed: event => {
                if (event.key === Qt.Key_C) {
                    root.copyCapture();
                    event.accepted = true;
                } else if (event.key === Qt.Key_S) {
                    root.saveCapture();
                    event.accepted = true;
                } else if (event.key === Qt.Key_E) {
                    root.editCapture();
                    event.accepted = true;
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                PanelHeading {
                    Layout.fillWidth: true
                    title: qsTr("Screenshot")
                    icon: "screenshot_region"
                }

                StyledRect {
                    visible: preview.status === Image.Ready && preview.sourceSize.width > 0
                    implicitWidth: dimsText.implicitWidth + Tokens.padding.medium * 2
                    implicitHeight: dimsText.implicitHeight + Tokens.padding.extraSmall * 2
                    radius: Tokens.rounding.full
                    color: Colours.palette.m3surfaceContainerHighest

                    StyledText {
                        id: dimsText
                        anchors.centerIn: parent
                        text: `${preview.sourceSize.width}×${preview.sourceSize.height}`
                        font: Tokens.font.mono.small
                        color: Colours.palette.m3onSurfaceVariant
                    }
                }
            }

            StyledRect {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(Math.round(root.height * 0.56), Math.max(180, preview.sourceSize.height > 0 ? Math.round(preview.width * preview.sourceSize.height / preview.sourceSize.width) : 260))
                radius: Tokens.rounding.medium
                color: Colours.palette.m3surfaceContainerLowest
                clip: true

                Image {
                    id: preview
                    anchors.fill: parent
                    anchors.margins: Tokens.padding.small
                    source: "file://" + root.path
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
            }

            StyledText {
                id: error
                visible: false
                text: qsTr("Could not complete the action. Try again.")
                color: Colours.palette.m3error
                font: Tokens.font.body.small
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                TextButton {
                    Layout.fillWidth: true
                    text: qsTr("Copy (C)")
                    onClicked: root.copyCapture()
                }
                TextButton {
                    Layout.fillWidth: true
                    text: qsTr("Save (S)")
                    onClicked: root.saveCapture()
                }
                TextButton {
                    Layout.fillWidth: true
                    text: qsTr("Edit (E)")
                    onClicked: root.editCapture()
                }
                TextButton {
                    type: TextButton.Tonal
                    text: qsTr("Cancel")
                    onClicked: root.destroy()
                }
            }
        }
    }
}
