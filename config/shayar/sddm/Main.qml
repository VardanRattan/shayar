import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Effects
import QtQuick.Layouts

Rectangle {
    id: root
    color: config.backgroundColor
    focus: true

    property bool pending: false
    property bool revealed: false
    property string errorText: ""
    property date now: new Date()
    readonly property string account: config.accountName || userModel.lastUser || ""
    property int sessionIndex: -1

    readonly property int hourNow: now.getHours()
    readonly property string dayPart: hourNow >= 5 && hourNow < 12 ? "morning"
        : hourNow >= 12 && hourNow < 17 ? "afternoon"
        : hourNow >= 17 && hourNow < 21 ? "evening"
        : "night"

    readonly property var greetings: ({
        morning: [
            "Good morning", "ਸਤ ਸ੍ਰੀ ਅਕਾਲ", "صبح بخیر", "सुप्रभात",
            "おはようございます", "좋은 아침", "Bonjour", "Buenos días",
            "Buongiorno", "Guten Morgen", "Bom dia", "صباح الخير",
            "Доброе утро", "Günaydın", "Καλημέρα"
        ],
        afternoon: [
            "Good afternoon", "ਸ਼ੁਭ ਦੁਪਹਿਰ", "دوپہر بخیر", "शुभ दोपहर",
            "こんにちは", "안녕하세요", "Bon après-midi", "Buenas tardes",
            "Buon pomeriggio", "Guten Tag", "Boa tarde", "مساء الخير",
            "Добрый день", "İyi günler", "Καλό απόγευμα"
        ],
        evening: [
            "Good evening", "ਸ਼ੁਭ ਸ਼ਾਮ", "شام بخیر", "शुभ संध्या",
            "こんばんは", "좋은 저녁", "Bonsoir", "Buenas tardes",
            "Buonasera", "Guten Abend", "Boa noite", "مساء الخير",
            "Добрый вечер", "İyi akşamlar", "Καλησπέρα"
        ],
        night: [
            "Good night", "ਸ਼ੁਭ ਰਾਤ", "شب بخیر", "शुभ रात्रि",
            "おやすみ", "좋은 밤", "Bonne nuit", "Buenas noches",
            "Buonanotte", "Gute Nacht", "Boa noite", "تصبح على خير",
            "Доброй ночи", "İyi geceler", "Καληνύχτα"
        ]
    })

    property int greetIndex: Math.floor(Math.random() * 15)
    property string currentGreeting: greetings[dayPart][greetIndex % greetings[dayPart].length]
    property real greetOpacity: 1
    property real greetShift: 0

    function pickNextGreeting() {
        const list = greetings[dayPart];
        let next = Math.floor(Math.random() * list.length);
        if (next === greetIndex % list.length)
            next = (next + 1) % list.length;
        greetIndex = next;
    }

    function showWelcome() {
        if (pending)
            return;
        password.clear();
        errorText = "";
        revealed = false;
        forceActiveFocus();
    }

    function reveal() {
        if (revealed)
            return;
        revealed = true;
        password.forceActiveFocus();
    }

    function chooseSession() {
        for (let i = 0; i < sessionNames.count; ++i) {
            if (sessionNames.textAt(i).toLowerCase().includes("hyprland")) {
                sessionIndex = i;
                errorText = "";
                return;
            }
        }
        errorText = "Hyprland session is unavailable.";
    }

    function login() {
        if (pending || !account || !password.text || sessionIndex < 0)
            return;
        pending = true;
        errorText = "";
        sddm.login(account, password.text, sessionIndex);
    }

    Component.onCompleted: {
        Qt.callLater(chooseSession);
        forceActiveFocus();
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.pending = false;
            root.errorText = "Incorrect password";
            password.clear();
            password.forceActiveFocus();
        }
    }

    Keys.onPressed: event => {
        if (!revealed) {
            reveal();
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape && !pending) {
            showWelcome();
            event.accepted = true;
        }
    }

    Controls.ComboBox {
        id: sessionNames
        visible: false
        model: sessionModel
        textRole: "name"
        onCountChanged: Qt.callLater(root.chooseSession)
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: root.now = new Date()
    }

    Timer {
        interval: 4600
        repeat: true
        running: !root.revealed
        onTriggered: greetSwap.restart()
    }

    SequentialAnimation {
        id: greetSwap
        ParallelAnimation {
            NumberAnimation { target: root; property: "greetOpacity"; to: 0; duration: 340; easing.type: Easing.InCubic }
            NumberAnimation { target: root; property: "greetShift"; to: -10; duration: 340; easing.type: Easing.InCubic }
        }
        ScriptAction { script: root.pickNextGreeting() }
        PropertyAction { target: root; property: "greetShift"; value: 10 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "greetOpacity"; to: 1; duration: 460; easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "greetShift"; to: 0; duration: 460; easing.type: Easing.OutCubic }
        }
    }

    // Full-screen blurred wallpaper (0.72 Stage 1 -> 1.0 Stage 2).
    Item {
        id: bgLayer
        anchors.fill: parent

        layer.enabled: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            blurEnabled: true
            blur: root.revealed ? 1.0 : 0.72
            blurMax: 56
            blurMultiplier: 1
            Behavior on blur {
                NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
            }
        }

        Image {
            anchors.fill: parent
            source: "wallpaper.png"
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }
    }

    // Calm dark scrim deepening smoothly on Stage 2.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: root.revealed ? 0.46 : 0.28
        Behavior on opacity {
            NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
        }
    }

    // Click anywhere on Stage 1 to open Stage 2 sign-in.
    MouseArea {
        anchors.fill: parent
        enabled: !root.revealed
        onClicked: root.reveal()
    }

    // Stage 1: full-screen ambient welcome with single-hue dominant-color gradient greeting.
    ColumnLayout {
        id: stageOne
        anchors.centerIn: parent
        spacing: 10
        opacity: root.revealed ? 0 : 1
        visible: opacity > 0

        transform: Translate {
            y: root.revealed ? -24 : 0
            Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        // Crisp multilingual greeting with smooth single-hue dominant-color shimmer (no mask box artifacts).
        Text {
            id: greetText
            Layout.alignment: Qt.AlignHCenter
            text: root.currentGreeting
            font.family: config.fontFamily || "Geist"
            font.pixelSize: 64
            font.weight: Font.DemiBold
            font.letterSpacing: -1.2
            opacity: root.greetOpacity
            color: config.accentColor

            transform: Translate { y: root.greetShift }

            SequentialAnimation on color {
                running: !root.revealed
                loops: Animation.Infinite
                ColorAnimation {
                    to: Qt.lighter(config.accentColor, 1.32)
                    duration: 2200
                    easing.type: Easing.InOutSine
                }
                ColorAnimation {
                    to: Qt.darker(config.accentColor, 1.25)
                    duration: 2200
                    easing.type: Easing.InOutSine
                }
                ColorAnimation {
                    to: config.accentColor
                    duration: 1800
                    easing.type: Easing.InOutSine
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.account
            color: config.textColor
            opacity: 0.92
            font.family: "Geist Mono"
            font.pixelSize: 16
            font.weight: Font.Medium
            font.letterSpacing: 1.8
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 12
            text: Qt.formatTime(root.now, "HH:mm")
            color: config.textColor
            font.family: "Geist Mono"
            font.pixelSize: 44
            font.weight: Font.DemiBold
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDate(root.now, "dddd · d MMM").toUpperCase()
            color: config.mutedColor
            font.family: "Geist Mono"
            font.pixelSize: 12
            font.letterSpacing: 2.0
        }
    }

    // Stage 2: 3-column bento visual twin of Lock Screen Content.qml (equal balanced side columns).
    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.max(420, root.width - 96)
        height: Math.max(360, root.height - 96)
        radius: 18
        color: Qt.alpha(config.panelColor, 0.80)
        border.width: 1
        border.color: Qt.alpha(config.outlineColor, 0.45)
        opacity: root.revealed ? 1 : 0
        visible: opacity > 0

        transform: Translate {
            y: root.revealed ? 0 : 18
            Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 36
            spacing: 32

            // Left column: Fetch-style info card + Shayar emblem card.
            ColumnLayout {
                visible: root.width >= 1020
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true
                spacing: 16

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: fetchCol.implicitHeight + 48
                    radius: 12
                    color: Qt.alpha(config.fieldColor, 0.72)
                    border.width: 1
                    border.color: Qt.alpha(config.outlineColor, 0.30)

                    ColumnLayout {
                        id: fetchCol
                        anchors.fill: parent
                        anchors.margins: 24
                        spacing: 11

                        Text {
                            text: "SYSTEM"
                            color: config.accentColor
                            font.family: "Geist Mono"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            font.letterSpacing: 1.8
                            Layout.bottomMargin: 4
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "USER"; color: config.mutedColor; font.family: "Geist Mono"; font.pixelSize: 12; Layout.fillWidth: true }
                            Text { text: root.account; color: config.textColor; font.family: "Geist Mono"; font.pixelSize: 12; font.weight: Font.DemiBold }
                        }

                        Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(config.outlineColor, 0.25) }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "SESSION"; color: config.mutedColor; font.family: "Geist Mono"; font.pixelSize: 12; Layout.fillWidth: true }
                            Text {
                                text: root.sessionIndex >= 0 ? "Hyprland" : "Unavailable"
                                color: root.sessionIndex >= 0 ? config.textColor : config.errorColor
                                font.family: "Geist Mono"
                                font.pixelSize: 12
                            }
                        }

                        Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(config.outlineColor, 0.25) }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "DESKTOP"; color: config.mutedColor; font.family: "Geist Mono"; font.pixelSize: 12; Layout.fillWidth: true }
                            Text { text: "Shayar"; color: config.textColor; font.family: "Geist Mono"; font.pixelSize: 12 }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 12
                    color: Qt.alpha(config.fieldColor, 0.72)
                    border.width: 1
                    border.color: Qt.alpha(config.outlineColor, 0.30)

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 14

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 72
                            Layout.preferredHeight: 72
                            radius: 36
                            color: config.accentColor

                            Image {
                                anchors.fill: parent
                                anchors.margins: 17
                                source: "logo.svg"
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Shayar"
                            color: config.textColor
                            font.family: config.fontFamily || "Geist"
                            font.pixelSize: 18
                            font.weight: Font.Medium
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDate(root.now, "d MMMM yyyy")
                            color: config.mutedColor
                            font.family: "Geist Mono"
                            font.pixelSize: 12
                        }
                    }
                }
            }

            // Center column: exact Lock Screen Center.qml order (Clock -> Date -> Taki Avatar -> Password).
            Item {
                Layout.preferredWidth: root.width >= 1020 ? 380 : -1
                Layout.fillWidth: root.width < 1020
                Layout.fillHeight: true

                ColumnLayout {
                    id: form
                    anchors.centerIn: parent
                    width: Math.min(parent.width, 360)
                    spacing: 18

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatTime(root.now, "HH:mm")
                        color: config.textColor
                        font.family: "Geist Mono"
                        font.pixelSize: 64
                        font.weight: Font.DemiBold
                        font.letterSpacing: -2
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: -12
                        text: Qt.formatDate(root.now, "dddd · d MMM").toUpperCase()
                        color: config.mutedColor
                        font.family: "Geist Mono"
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        font.letterSpacing: 1.8
                    }

                    // Circular Taki avatar with crisp 2px accent ring halo.
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 16
                        Layout.bottomMargin: 8
                        Layout.preferredWidth: 128
                        Layout.preferredHeight: 128

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: "transparent"
                            border.width: 2
                            border.color: Qt.alpha(config.accentColor, 0.72)
                        }

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 5
                            radius: width / 2
                            color: config.accentColor

                            Image {
                                anchors.fill: parent
                                source: "avatar.png"
                                fillMode: Image.PreserveAspectCrop
                                smooth: true
                            }
                        }
                    }

                    // Sleek inline password row with smooth focus border & integrated arrow button.
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 50
                        radius: 10
                        color: Qt.alpha(config.fieldColor, 0.90)
                        border.width: 1
                        border.color: password.activeFocus ? config.accentColor : Qt.alpha(config.outlineColor, 0.45)

                        Behavior on border.color {
                            ColorAnimation { duration: 140 }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 6
                            spacing: 8

                            Controls.TextField {
                                id: password
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                echoMode: TextInput.Password
                                placeholderText: "Password"
                                placeholderTextColor: config.mutedColor
                                color: config.textColor
                                font.family: config.fontFamily || "Geist"
                                font.pixelSize: 14
                                enabled: !root.pending
                                background: Item {}

                                Keys.onReturnPressed: root.login()
                                Keys.onEnterPressed: root.login()
                                Keys.onEscapePressed: root.showWelcome()
                            }

                            Rectangle {
                                Layout.preferredWidth: 38
                                Layout.preferredHeight: 38
                                radius: 8
                                color: password.text.length > 0 ? config.accentColor : Qt.alpha(config.outlineColor, 0.25)
                                scale: submitMouse.pressed ? 0.94 : 1.0

                                Behavior on color { ColorAnimation { duration: 140 } }
                                Behavior on scale { NumberAnimation { duration: 100 } }

                                Text {
                                    anchors.centerIn: parent
                                    anchors.verticalCenterOffset: -1
                                    text: root.pending ? "…" : "→"
                                    color: password.text.length > 0 ? config.accentTextColor : config.mutedColor
                                    font.family: config.fontFamily || "Geist"
                                    font.pixelSize: 18
                                    font.weight: Font.Medium
                                }

                                MouseArea {
                                    id: submitMouse
                                    anchors.fill: parent
                                    cursorShape: password.text.length > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.login()
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        visible: root.errorText !== ""
                        text: root.errorText
                        color: config.errorColor
                        font.family: "Geist Mono"
                        font.pixelSize: 12
                    }
                }
            }

            // Right column: Power card (Resources slot) + Status card (NotifDock slot).
            ColumnLayout {
                visible: root.width >= 1020
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true
                spacing: 16

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: sysCol.implicitHeight + 48
                    radius: 12
                    color: Qt.alpha(config.fieldColor, 0.72)
                    border.width: 1
                    border.color: Qt.alpha(config.outlineColor, 0.30)

                    ColumnLayout {
                        id: sysCol
                        anchors.fill: parent
                        anchors.margins: 24
                        spacing: 12

                        Text {
                            text: "POWER"
                            color: config.accentColor
                            font.family: "Geist Mono"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            font.letterSpacing: 1.8
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 54
                                radius: 10
                                color: restartArea.containsMouse ? Qt.alpha(config.accentColor, 0.16) : Qt.alpha(config.panelColor, 0.65)
                                border.width: 1
                                border.color: restartArea.containsMouse ? Qt.alpha(config.accentColor, 0.55) : Qt.alpha(config.outlineColor, 0.35)
                                scale: restartArea.pressed ? 0.97 : 1.0

                                Behavior on color { ColorAnimation { duration: 120 } }
                                Behavior on scale { NumberAnimation { duration: 100 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "Restart"
                                    color: config.textColor
                                    font.family: config.fontFamily || "Geist"
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                }

                                MouseArea {
                                    id: restartArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: sddm.reboot()
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 54
                                radius: 10
                                color: powerArea.containsMouse ? Qt.alpha(config.errorColor, 0.18) : Qt.alpha(config.panelColor, 0.65)
                                border.width: 1
                                border.color: powerArea.containsMouse ? Qt.alpha(config.errorColor, 0.55) : Qt.alpha(config.outlineColor, 0.35)
                                scale: powerArea.pressed ? 0.97 : 1.0

                                Behavior on color { ColorAnimation { duration: 120 } }
                                Behavior on scale { NumberAnimation { duration: 100 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "Shut down"
                                    color: powerArea.containsMouse ? config.errorColor : config.textColor
                                    font.family: config.fontFamily || "Geist"
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                }

                                MouseArea {
                                    id: powerArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: sddm.powerOff()
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 12
                    color: Qt.alpha(config.fieldColor, 0.72)
                    border.width: 1
                    border.color: Qt.alpha(config.outlineColor, 0.30)

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 10

                        Image {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 56
                            Layout.preferredHeight: 56
                            source: "logo.svg"
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            opacity: 0.72
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Ready to sign in"
                            color: config.textColor
                            font.family: config.fontFamily || "Geist"
                            font.pixelSize: 15
                            font.weight: Font.Medium
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.account + " · " + (root.sessionIndex >= 0 ? "Hyprland" : "No session")
                            color: config.mutedColor
                            font.family: "Geist Mono"
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }
}
