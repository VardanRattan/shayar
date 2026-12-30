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

    // Stage 2: spacious glassy sign-in card with inline pill-free hairline password input.
    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(root.width - 96, 460)
        height: form.implicitHeight + 80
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

        ColumnLayout {
            id: form
            anchors.centerIn: parent
            width: parent.width - 80
            spacing: 18

            // Circular avatar badge with accent ring halo.
            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 92
                Layout.preferredHeight: 92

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

            ColumnLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 4

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.account
                    color: config.textColor
                    font.family: config.fontFamily || "Geist"
                    font.pixelSize: 26
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatTime(root.now, "HH:mm") + "  ·  " + Qt.formatDate(root.now, "dddd, d MMM")
                    color: config.mutedColor
                    font.family: "Geist Mono"
                    font.pixelSize: 12
                }
            }

            // Sleek inline password row with integrated arrow submit button.
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                radius: 12
                color: Qt.alpha(config.fieldColor, 0.90)
                border.width: 1
                border.color: password.activeFocus ? config.accentColor : Qt.alpha(config.outlineColor, 0.45)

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
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        radius: 8
                        color: password.text.length > 0 ? config.accentColor : Qt.alpha(config.outlineColor, 0.25)

                        Text {
                            anchors.centerIn: parent
                            text: root.pending ? "…" : "→"
                            color: password.text.length > 0 ? config.accentTextColor : config.mutedColor
                            font.family: config.fontFamily || "Geist"
                            font.pixelSize: 18
                            font.weight: Font.Medium
                        }

                        MouseArea {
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
}
