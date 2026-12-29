pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Shayar.Config
import Shayar.I18n
import qs.components
import qs.services

Item {
    id: root

    anchors.top: parent.top
    anchors.bottom: parent.bottom
    implicitWidth: Tokens.sizes.dashboard.dateTimeWidth

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: Time.hourStr
            color: Colours.palette.m3onSurface
            font: Tokens.font.clock.size(30).weight(Font.DemiBold).build()
        }

        StyledRect {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Tokens.spacing.extraSmall
            Layout.bottomMargin: Tokens.spacing.extraSmall
            implicitWidth: 20
            implicitHeight: 2
            radius: Tokens.rounding.full
            color: Colours.palette.m3primary
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: Time.minuteStr
            color: Colours.palette.m3onSurface
            font: Tokens.font.clock.size(30).weight(Font.DemiBold).build()
        }

        Loader {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Tokens.spacing.extraSmall
            Layout.bottomMargin: Tokens.spacing.extraSmall
            asynchronous: true
            active: Config.dashboard.showClockSeconds
            visible: active

            sourceComponent: StyledRect {
                implicitWidth: 12
                implicitHeight: 1
                radius: Tokens.rounding.full
                color: Qt.alpha(Colours.palette.m3primary, 0.6)
            }
        }
        Loader {
            Layout.alignment: Qt.AlignHCenter
            asynchronous: true
            active: Config.dashboard.showClockSeconds
            visible: active

            sourceComponent: StyledText {
                text: Time.format("ss")
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.clock.size(22).weight(Font.Medium).build()
            }
        }

        Loader {
            asynchronous: true
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Tokens.spacing.extraSmall

            active: Units.twelveHourClock
            visible: active

            sourceComponent: StyledText {
                text: Time.amPmStr
                color: Colours.palette.m3primary
                font: Tokens.font.label.small
            }
        }
    }
}
