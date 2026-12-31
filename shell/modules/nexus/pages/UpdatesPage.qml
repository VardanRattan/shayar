import QtQuick
import QtQuick.Layouts
import Quickshell
import Shayar.Config
import qs.modules.nexus.common

PageBase {
    id: root
    title: qsTr("Updates")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.cappedWidth
        spacing: Tokens.spacing.medium

        RowButton {
            first: true
            last: true
            icon: "terminal"
            text: qsTr("Open system updater")
            subtext: qsTr("Review packages and confirm in your terminal")
            onClicked: Quickshell.execDetached([...GlobalConfig.general.apps.terminal, "-e",
                Quickshell.env("HOME") + "/.config/shayar/scripts/shayar-install-system-updates"])
        }
    }
}
