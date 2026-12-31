pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Shayar.Config
import qs.components
import qs.components.controls
import qs.services

StyledRect {
    id: root

    required property real centerScale
    required property int centerWidth
    required property var lock

    implicitWidth: Math.min(340, Math.max(260, Math.round(centerWidth * 0.88)))
    implicitHeight: input.implicitHeight + Tokens.padding.small * 2

    color: Qt.alpha(Colours.palette.m3surfaceContainer, 0.88)
    radius: 10
    border.width: 1
    border.color: root.lock.pam.buffer
        ? Qt.alpha(Colours.palette.m3primary, 0.72)
        : Qt.alpha(Colours.palette.m3outlineVariant, 0.35)

    focus: true
    onActiveFocusChanged: {
        if (!activeFocus)
            forceActiveFocus();
    }

    Keys.onPressed: event => {
        if (root.lock.unlocking)
            return;

        // On Stage 1 ambient clock, Enter opens Stage 2 cleanly without submitting an empty password.
        if (!root.lock.signInOpen) {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.lock.openSignIn();
                event.accepted = true;
                return;
            }
            if (event.key === Qt.Key_Escape) {
                event.accepted = true;
                return;
            }
            root.lock.openSignIn();
        }

        if (event.key === Qt.Key_Escape && !root.lock.pam.buffer) {
            root.lock.signInOpen = false;
            event.accepted = true;
            return;
        }
        if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return)
            inputField.placeholder.animate = false;

        root.lock.pam.handleKey(event);
    }

    Behavior on implicitWidth {
        Anim {}
    }

    StateLayer {
        hoverEnabled: false
        cursorShape: Qt.IBeamCursor
        onClicked: parent.forceActiveFocus()
    }

    RowLayout {
        id: input

        anchors.fill: parent
        anchors.margins: Tokens.padding.extraSmall
        spacing: Tokens.spacing.medium

        Item {
            id: iconWrapper

            Layout.fillHeight: true
            implicitWidth: height

            AnimLoader {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: sourceComponent === iconComp ? 1 : 0
                sourceComp: root.lock.pam.passwd.active || root.lock.pam.face.active ? loadingComp : iconComp
            }

            Component {
                id: iconComp

                MaterialIcon {
                    animate: true
                    text: {
                        if (inputField.showPassword)
                            return "visibility";
                        if (root.lock.pam.fprint.tries >= GlobalConfig.lock.maxFprintTries) {
                            if (root.lock.pam.face.canAttempt)
                                return "face";
                            return "fingerprint_off";
                        }
                        if (root.lock.pam.fprint.active)
                            return "fingerprint";
                        if (root.lock.pam.face.canAttempt)
                            return "face";
                        return "lock";
                    }
                    color: !root.lock.pam.face.canAttempt && root.lock.pam.fprint.tries >= GlobalConfig.lock.maxFprintTries ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.builders.medium.scale(root.centerScale).build()
                    fill: text === "face" || text === "visibility"

                    StateLayer {
                        anchors.fill: undefined
                        anchors.centerIn: parent
                        implicitWidth: {
                            const w = parent.implicitHeight + Tokens.padding.small * 2;
                            return w + (w % 2);
                        }
                        implicitHeight: implicitWidth
                        radius: Tokens.rounding.full

                        onClicked: {
                            parent.animate = false;
                            inputField.showPassword = !inputField.showPassword;
                            parent.animate = true;
                        }
                    }
                }
            }

            Component {
                id: loadingComp

                LoadingIndicator {
                    implicitSize: iconWrapper.height - Tokens.padding.small * 2
                }
            }
        }

        InputField {
            id: inputField

            Layout.fillWidth: true
            Layout.fillHeight: true

            centerScale: root.centerScale
            pam: root.lock.pam
        }

        StyledRect {
            id: enterButton

            implicitWidth: 34
            implicitHeight: 34
            radius: 8
            color: root.lock.pam.buffer ? Colours.palette.m3primary : Colours.layer(Colours.palette.m3surfaceContainerHigh, 1)

            Behavior on color {
                CAnim {}
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: root.lock.pam.buffer ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.lock.pam.buffer && root.lock.pam.passwd.start()
            }

            MaterialIcon {
                anchors.centerIn: parent
                text: "arrow_forward"
                color: root.lock.pam.buffer ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
            }
        }
    }
}
