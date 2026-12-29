import QtQuick
import QtQuick.Layouts
import Shayar.Config
import qs.services

RowLayout {
    id: root

    required property string title
    required property string icon
    spacing: Tokens.spacing.small

    StyledRect {
        implicitWidth: implicitHeight
        implicitHeight: Math.round((PanelTokens.values.toggle_button_size ?? 32)
            + (PanelTokens.values.border_width ?? 1) * 2)
        radius: Tokens.rounding.medium
        color: PanelTokens.color("selected", Colours.palette, Colours.tPalette)

        MaterialIcon {
            anchors.centerIn: parent
            text: root.icon
            fontStyle: Tokens.font.icon.medium
            color: Colours.palette.m3onPrimaryContainer
        }
    }

    StyledText {
        Layout.fillWidth: true
        text: root.title
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font: Tokens.font.title.medium
        color: Colours.palette.m3onSurface
    }
}
