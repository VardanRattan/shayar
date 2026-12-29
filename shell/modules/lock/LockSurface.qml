pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Wayland
import Shayar.Config
import Shayar.I18n
import Shayar.Multimedia
import Shayar.State
import qs.components
import qs.services

WlSessionLockSurface {
    id: root

    required property WlSessionLock lock
    required property Pam pam

    readonly property alias unlocking: unlockAnim.running
    // Two-stage Shayar lock flow: calm ambient clock first, glassy sign-in card on key/click.
    property bool signInOpen: false

    contentItem.Config.screen: screen.name
    contentItem.Tokens.screen: screen.name

    color: "transparent"

    function openSignIn(): void {
        if (!signInOpen && !unlocking)
            signInOpen = true;
    }

    Connections {
        function onUnlock(): void {
            unlockAnim.start();
        }

        target: root.lock
    }

    Connections {
        function onBufferChanged(): void {
            if (root.pam.buffer && !root.signInOpen)
                root.signInOpen = true;
        }

        target: root.pam
    }

    SequentialAnimation {
        id: unlockAnim

        ParallelAnimation {
            Anim {
                target: lockContent
                property: "opacity"
                to: 0
                type: Anim.StandardSmall
            }
            Anim {
                target: ambientClock
                property: "opacity"
                to: 0
                type: Anim.StandardSmall
            }
            Anim {
                target: background
                property: "opacity"
                to: 0
                type: Anim.StandardLarge
            }
        }
        PropertyAction {
            target: root.lock
            property: "locked"
            value: false
        }
    }

    // Smooth entry fade (replaces the upstream spinning-padlock animation).
    NumberAnimation {
        target: background
        property: "opacity"
        from: 0
        to: 1
        duration: 280
        easing.type: Easing.OutCubic
        running: true
    }

    // Click anywhere on Stage 1 to open Stage 2 sign-in.
    MouseArea {
        anchors.fill: parent
        enabled: !root.signInOpen
        onClicked: root.openSignIn()
    }

    Item {
        id: background

        anchors.fill: parent
        opacity: 0

        layer.enabled: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            blurEnabled: true
            blur: root.signInOpen ? 1.0 : 0.72
            blurMax: 56
            blurMultiplier: 1

            Behavior on blur {
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutCubic
                }
            }
        }

        Loader {
            anchors.fill: parent
            sourceComponent: Config.lock.useWallpaper ? wallpaperBackground : screencopyBackground
        }
    }

    // Calm dark scrim deepening smoothly when entering Stage 2.
    StyledRect {
        anchors.fill: parent
        color: Colours.palette.m3scrim
        opacity: background.opacity * (root.signInOpen ? 0.48 : 0.24)

        Behavior on opacity {
            NumberAnimation {
                duration: 240
                easing.type: Easing.OutCubic
            }
        }
    }

    Component {
        id: screencopyBackground

        ScreencopyView {
            captureSource: root.screen
        }
    }

    Component {
        id: wallpaperBackground

        Visual {
            source: Wallpapers.current
            playing: PersistentState.wallpaperPlaying
        }
    }

    // Stage 1: animated multilingual gradient greeting (time-of-day aware, random global languages).
    ColumnLayout {
        id: ambientClock

        readonly property int hourNow: {
            const h = parseInt(Time.format("HH"), 10);
            return isNaN(h) ? 12 : h;
        }
        readonly property string dayPart: hourNow >= 5 && hourNow < 12 ? "morning"
            : hourNow >= 12 && hourNow < 17 ? "afternoon"
            : hourNow >= 17 && hourNow < 21 ? "evening"
            : "night"

        readonly property var greetings: ({
            morning: [
                "Good morning",
                "ਸਤ ਸ੍ਰੀ ਅਕਾਲ",
                "صبح بخیر",
                "सुप्रभात",
                "おはようございます",
                "좋은 아침",
                "Bonjour",
                "Buenos días",
                "Buongiorno",
                "Guten Morgen",
                "Bom dia",
                "صباح الخير",
                "Доброе утро",
                "Günaydın",
                "Καλημέρα"
            ],
            afternoon: [
                "Good afternoon",
                "ਸ਼ੁਭ ਦੁਪਹਿਰ",
                "دوپہر بخیر",
                "शुभ दोपहर",
                "こんにちは",
                "안녕하세요",
                "Bon après-midi",
                "Buenas tardes",
                "Buon pomeriggio",
                "Guten Tag",
                "Boa tarde",
                "مساء الخير",
                "Добрый день",
                "İyi günler",
                "Καλό απόγευμα"
            ],
            evening: [
                "Good evening",
                "ਸ਼ੁਭ ਸ਼ਾਮ",
                "شام بخیر",
                "शुभ संध्या",
                "こんばんは",
                "좋은 저녁",
                "Bonsoir",
                "Buenas tardes",
                "Buonasera",
                "Guten Abend",
                "Boa noite",
                "مساء الخير",
                "Добрый вечер",
                "İyi akşamlar",
                "Καλησπέρα"
            ],
            night: [
                "Good night",
                "ਸ਼ੁਭ ਰਾਤ",
                "شب بخیر",
                "शुभ रात्रि",
                "おやすみ",
                "좋은 밤",
                "Bonne nuit",
                "Buenas noches",
                "Buonanotte",
                "Gute Nacht",
                "Boa noite",
                "تصبح على خير",
                "Доброй ночи",
                "İyi geceler",
                "Καληνύχτα"
            ]
        })

        property int greetIndex: Math.floor(Math.random() * 15)
        property string currentGreeting: {
            const list = greetings[dayPart];
            return list[greetIndex % list.length];
        }
        property real greetOpacity: 1
        property real greetShift: 0

        function pickNextGreeting(): void {
            const list = greetings[dayPart];
            if (list.length <= 1)
                return;
            let next = Math.floor(Math.random() * list.length);
            if (next === greetIndex % list.length)
                next = (next + 1) % list.length;
            greetIndex = next;
        }

        Timer {
            running: !root.signInOpen && !root.unlocking && !Config.lock.hidden
            interval: 4600
            repeat: true
            onTriggered: greetSwap.restart()
        }

        SequentialAnimation {
            id: greetSwap

            ParallelAnimation {
                NumberAnimation { target: ambientClock; property: "greetOpacity"; to: 0; duration: 360; easing.type: Easing.InCubic }
                NumberAnimation { target: ambientClock; property: "greetShift"; to: -10; duration: 360; easing.type: Easing.InCubic }
            }
            ScriptAction { script: ambientClock.pickNextGreeting() }
            PropertyAction { target: ambientClock; property: "greetShift"; value: 10 }
            ParallelAnimation {
                NumberAnimation { target: ambientClock; property: "greetOpacity"; to: 1; duration: 480; easing.type: Easing.OutCubic }
                NumberAnimation { target: ambientClock; property: "greetShift"; to: 0; duration: 480; easing.type: Easing.OutCubic }
            }
        }

        anchors.centerIn: parent
        spacing: Tokens.spacing.small
        visible: !Config.lock.hidden && opacity > 0
        opacity: root.signInOpen ? 0 : background.opacity

        transform: Translate {
            y: root.signInOpen ? -24 : 0
            Behavior on y {
                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutCubic
                }
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }

        // Animated colorful gradient greeting (gliding rainbow-pastel spectrum masked to text).
        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: Tokens.spacing.extraSmall
            implicitWidth: Math.min((root.screen?.width ?? 1280) - 96, Math.max(260, Math.ceil(greetText.implicitWidth) + 24))
            implicitHeight: Math.ceil(greetText.implicitHeight) + 12
            opacity: ambientClock.greetOpacity

            transform: Translate {
                y: ambientClock.greetShift
            }

            // Text alpha mask directly on StyledText (no outer clip/box artifact).
            StyledText {
                id: greetText
                anchors.centerIn: parent
                text: ambientClock.currentGreeting
                font: Tokens.font.title.builders.large.size(64).weight(Font.DemiBold).letterSpacing(-1.2).build()
                color: "#ffffff"
                visible: false
                layer.enabled: true
                layer.smooth: true
            }

            // Gliding dominant-UI-color gradient masked strictly through the text alpha.
            Item {
                id: greetShaderArea
                width: Math.ceil(greetText.implicitWidth)
                height: Math.ceil(greetText.implicitHeight)
                anchors.centerIn: parent

                layer.enabled: true
                layer.smooth: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: greetText
                    maskThresholdMin: 0.05
                    maskSpreadAtMin: 0.9
                    autoPaddingEnabled: false
                }

                Rectangle {
                    id: greetGradient
                    height: parent.height
                    width: parent.width * 2.6

                    property real phase: 0
                    x: -phase * (width - parent.width)

                    NumberAnimation on phase {
                        running: !root.signInOpen && !UPower.onBattery && !Config.lock.hidden
                        from: 0
                        to: 1
                        duration: 5000
                        loops: Animation.Infinite
                    }

                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Colours.palette.m3primary }
                        GradientStop { position: 0.25; color: Colours.palette.m3onSurface }
                        GradientStop { position: 0.50; color: Colours.palette.m3tertiary }
                        GradientStop { position: 0.75; color: Colours.palette.m3secondary }
                        GradientStop { position: 1.0; color: Colours.palette.m3primary }
                    }
                }
            }
        }

        // Account name directly beneath greeting.
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: Quickshell.env("USER") || "shayar"
            font: Tokens.font.mono.builders.medium.weight(Font.Medium).letterSpacing(1.8).build()
            color: Colours.palette.m3onSurface
            opacity: 0.92
        }

        // Crisp time + date + compact status row.
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Tokens.spacing.medium
            text: Time.format("HH:mm")
            font: Tokens.font.mono.builders.large.size(44).weight(Font.DemiBold).letterSpacing(1).build()
            color: Colours.palette.m3onSurface
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: Time.format("dddd · d MMM").toUpperCase()
            font: Tokens.font.mono.builders.small.weight(Font.Medium).letterSpacing(2.0).build()
            color: Colours.palette.m3onSurfaceVariant
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Tokens.spacing.small
            spacing: Tokens.spacing.medium

            RowLayout {
                visible: UPower.displayDevice.isLaptopBattery
                spacing: 4

                MaterialIcon {
                    text: UPower.onBattery ? "battery_5_bar" : "bolt"
                    fontStyle: Tokens.font.icon.small
                    color: UPower.onBattery ? Colours.palette.m3tertiary : Colours.palette.m3primary
                }

                StyledText {
                    text: `${Math.round(UPower.displayDevice.percentage * 100)}%`
                    font: Tokens.font.mono.small
                    color: Colours.palette.m3onSurfaceVariant
                }
            }

            StyledText {
                visible: Notifs.notClosed.length > 0
                text: `${Notifs.notClosed.length} notification${Notifs.notClosed.length === 1 ? "" : "s"}`
                font: Tokens.font.mono.small
                color: Colours.palette.m3primary
            }
        }
    }

    // Subtle bottom prompt on Stage 1.
    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Tokens.padding.extraLarge * 1.5
        visible: !Config.lock.hidden && opacity > 0
        opacity: root.signInOpen ? 0 : background.opacity * 0.72
        text: Tr.tr("Press any key or click to unlock")
        font: Tokens.font.mono.builders.small.scale(0.9).letterSpacing(0.8).build()
        color: Colours.palette.m3onSurfaceVariant

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }
    }

    // Stage 2: crisp translucent glassy sign-in card (keeps Content mounted so PAM captures the first keystroke).
    StyledRect {
        id: lockContent

        anchors.centerIn: parent
        width: Math.max(420, (root.screen?.width ?? 1280) - 96)
        height: Math.max(360, (root.screen?.height ?? 900) - 96)
        radius: 16
        color: Qt.alpha(Colours.tPalette.m3surface, 0.78)
        border.width: 1
        border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.34)
        visible: !Config.lock.hidden
        opacity: root.signInOpen ? 1 : 0

        transform: Translate {
            y: root.signInOpen ? 0 : 18
            Behavior on y {
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutCubic
                }
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }

        // Pressing Escape on Stage 2 returns calmly to Stage 1 ambient clock.
        Keys.onEscapePressed: {
            if (root.signInOpen && !root.pam.buffer)
                root.signInOpen = false;
        }

        Content {
            id: content

            anchors.fill: parent
            anchors.margins: Tokens.padding.large

            lock: root
        }
    }
}
