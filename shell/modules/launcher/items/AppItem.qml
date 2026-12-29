import QtQuick
import Quickshell
import Quickshell.Widgets
import Shayar.Config
import qs.components
import qs.services
import qs.utils
import qs.modules.launcher.services

Item {
    id: root

    required property var modelData
    readonly property bool shortcut: !!modelData?.symbol

    function onClicked(): void {
        root.screenState.launcher = false;
        if (shortcut)
            modelData.run();
        else
            Apps.launch(modelData);
    }
    required property ScreenState screenState

    implicitHeight: Tokens.sizes.launcher.itemHeight

    anchors.left: parent?.left
    anchors.right: parent?.right

    StateLayer {
        radius: 8
        onClicked: root.onClicked()
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: Tokens.padding.medium
        anchors.rightMargin: Tokens.padding.medium
        anchors.margins: Tokens.padding.small

        IconImage {
            id: icon

            asynchronous: true
            source: !root.shortcut ? Quickshell.iconPath(root.modelData?.icon, "image-missing") : ""
            MaterialIcon {
                anchors.centerIn: parent
                visible: root.shortcut
                text: root.modelData?.symbol ?? ""
                color: Colours.palette.m3primary
                fontStyle: Tokens.font.icon.large
            }
            implicitSize: parent.height * 0.8

            anchors.verticalCenter: parent.verticalCenter
        }

        Item {
            anchors.left: icon.right
            anchors.leftMargin: Tokens.spacing.medium
            anchors.verticalCenter: icon.verticalCenter

            implicitWidth: parent.width - icon.width - favouriteIcon.width
            implicitHeight: name.implicitHeight + comment.implicitHeight

            StyledText {
                id: name

                text: root.modelData?.name ?? ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                width: parent.width - Tokens.spacing.medium
                font: Tokens.font.body.medium
            }

            StyledText {
                id: comment

                textFormat: Text.PlainText
                text: (root.modelData?.comment || root.modelData?.genericName || root.modelData?.name) ?? ""
                font: Tokens.font.body.small
                color: Colours.palette.m3outline

                elide: Text.ElideRight
                width: root.width - icon.width - favouriteIcon.width - Tokens.rounding.extraLargeIncreased

                anchors.top: name.bottom
            }
        }

        Loader {
            id: favouriteIcon

            asynchronous: true
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            active: !root.shortcut && root.modelData && Strings.testRegexList(GlobalConfig.launcher.favouriteApps, root.modelData.id)

            sourceComponent: MaterialIcon {
                text: "favorite"
                fill: 1
                color: Colours.palette.m3primary
            }
        }
    }
}
