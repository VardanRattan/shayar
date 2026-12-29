import QtQuick
import QtQuick.Layouts
import Shayar.Config
import Shayar.I18n
import qs.components
import qs.services

StyledRect {
    id: root

    required property string modelData
    readonly property int count: Notifs.groups.get(modelData)?.active.length ?? 0

    width: ListView.view?.width ?? 0
    implicitHeight: row.implicitHeight + Tokens.padding.medium * 2
    radius: Tokens.rounding.medium
    color: Colours.tPalette.m3surfaceContainerHigh

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: Tokens.padding.medium
        spacing: Tokens.spacing.small

        MaterialIcon {
            text: "notifications"
            color: Colours.palette.m3primary
        }

        StyledText {
            Layout.fillWidth: true
            text: root.modelData || Tr.tr("Unknown sender")
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font: Tokens.font.title.small
        }

        StyledRect {
            implicitWidth: count.implicitWidth + Tokens.padding.medium * 2
            implicitHeight: count.implicitHeight + Tokens.padding.extraSmall * 2
            radius: Tokens.rounding.full
            color: Colours.palette.m3primaryContainer

            StyledText {
                id: count
                anchors.centerIn: parent
                text: root.count
                color: Colours.palette.m3onPrimaryContainer
                font: Tokens.font.label.large
            }
        }
    }
}
