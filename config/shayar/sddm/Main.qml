import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Rectangle {
    id: root
    color: config.backgroundColor
    property bool pending: false
    property bool revealed: false
    readonly property string account: config.accountName || userModel.lastUser || ""
    property int sessionIndex: -1
    readonly property string greeting: now.getHours() < 5 ? "Good night" : now.getHours() < 12 ? "Good morning" : now.getHours() < 17 ? "Good afternoon" : now.getHours() < 22 ? "Good evening" : "Good night"

    function showWelcome() {
        if (pending)
            return;
        password.clear();
        revealed = false;
        forceActiveFocus();
    }
    function reveal() {
        if (revealed)
            return;
        revealed = true;
        password.forceActiveFocus();
    }
    Component.onCompleted: {
        Qt.callLater(chooseSession);
        forceActiveFocus();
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
    focus: true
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
    property string errorText: ""
    property date now: new Date()
    readonly property real unit: Number(config.unit)
    readonly property real corner: Number(config.corner)
    readonly property bool wide: width >= unit * 70

    function login() {
        if (pending || !account || !password.text || sessionIndex < 0)
            return;
        pending = true;
        errorText = "";
        sddm.login(account, password.text, sessionIndex);
    }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: root.now = new Date() }
    Image {
        anchors.fill: parent
        source: "wallpaper.png"
        fillMode: Image.PreserveAspectCrop
    }
    Rectangle { anchors.fill: parent; color: config.backgroundColor; opacity: Number(config.backdropOpacity) }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(root.width - root.unit * 4, root.unit * (root.wide ? 74 : 35))
        height: Math.min(root.height - root.unit * 4, Math.max((root.revealed ? form.implicitHeight : welcome.implicitHeight) + root.unit * 6, root.unit * 40))
        radius: root.corner
        color: config.panelColor
        border.width: 1
        border.color: config.outlineColor

        Rectangle {
            visible: root.wide
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: root.unit
            width: parent.width * 0.46
            radius: Math.max(0, root.corner - root.unit)
            color: config.backgroundColor
            clip: true

            Image {
                anchors.fill: parent
                source: "wallpaper.png"
                fillMode: Image.PreserveAspectCrop
                opacity: 0.55
            }
            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: root.unit * 2
                spacing: root.unit / 2
                Text {
                    text: Qt.formatTime(root.now, "HH:mm")
                    color: config.textColor
                    font.family: config.fontFamily
                    font.pixelSize: Number(config.clockSize)
                    font.weight: Font.Light
                }
                Text {
                    text: Qt.formatDate(root.now, "dddd, d MMMM")
                    color: config.textColor
                    font.family: config.fontFamily
                    font.pixelSize: Number(config.bodySize)
                }
            }
            Text {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.margins: root.unit * 2
                text: "Shayar"
                color: config.textColor
                font.family: config.fontFamily
                font.pixelSize: Number(config.titleSize)
            }
        }

        ColumnLayout {
            id: welcome
            visible: !root.revealed
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: root.unit * 3
            width: root.wide ? card.width * 0.5 - root.unit * 5 : card.width - root.unit * 6
            spacing: root.unit * 2
            Image {
                Layout.fillWidth: true
                Layout.preferredHeight: root.unit * 12
                source: "picture.png"
                fillMode: Image.PreserveAspectFit
            }
            Text {
                Layout.fillWidth: true
                text: root.greeting + ", " + root.account
                color: config.textColor
                font.family: config.fontFamily
                font.pixelSize: Number(config.titleSize)
                wrapMode: Text.WordWrap
            }
            Text {
                text: "Press any key to sign in"
                color: config.mutedColor
                font.family: config.fontFamily
                font.pixelSize: Number(config.bodySize)
            }
            MouseArea { Layout.fillWidth: true; Layout.preferredHeight: root.unit * 3; onClicked: root.reveal(); cursorShape: Qt.PointingHandCursor }
        }
        ColumnLayout {
            id: form
            visible: root.revealed
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: root.unit * 3
            width: root.wide ? card.width * 0.5 - root.unit * 5 : card.width - root.unit * 6
            spacing: root.unit * 1.5

            Rectangle {
                Layout.preferredWidth: root.unit * 5
                Layout.preferredHeight: width
                radius: width / 2
                color: config.accentColor
                Image {
                    anchors.fill: parent
                    anchors.margins: root.unit
                    source: "avatar.svg"
                    fillMode: Image.PreserveAspectFit
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: root.unit / 2
                Text {
                    text: "Welcome back"
                    font.family: config.fontFamily
                    font.pixelSize: Number(config.titleSize)
                    font.weight: Font.DemiBold
                    color: config.textColor
                }
                Text {
                    text: "Your workspace is ready."
                    color: config.mutedColor
                    font.family: config.fontFamily
                    font.pixelSize: Number(config.bodySize)
                }
            }
            Text {
                text: root.account
                color: config.accentColor
                font.family: config.fontFamily
                font.pixelSize: Number(config.titleSize)
            }
            Field {
                id: password
                placeholderText: "Password"
                Accessible.name: "Password"
                echoMode: TextInput.Password
                onAccepted: root.login()
            }
            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.errorText
                color: config.errorColor
                font.family: config.fontFamily
                wrapMode: Text.WordWrap
                Accessible.role: Accessible.AlertMessage
            }
            Action {
                Layout.fillWidth: true
                text: root.pending ? "Signing in…" : "Sign in  →"
                enabled: !root.pending && root.account.length > 0 && password.text.length > 0 && sessionIndex >= 0
                primary: true
                onClicked: root.login()
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: root.unit
                Action { Layout.fillWidth: true; text: "Restart"; enabled: sddm.canReboot && !root.pending; onClicked: sddm.reboot() }
                Action { Layout.fillWidth: true; text: "Shut down"; enabled: sddm.canPowerOff && !root.pending; onClicked: sddm.powerOff() }
            }
        }
    }
    component Field: Controls.TextField {
        id: field
        Layout.fillWidth: true
        implicitHeight: root.unit * 4
        leftPadding: root.unit * 1.25
        rightPadding: leftPadding
        color: config.textColor
        placeholderTextColor: config.mutedColor
        font.family: config.fontFamily
        font.pixelSize: Number(config.bodySize)
        selectByMouse: true
        enabled: root.revealed && !root.pending
        Keys.onEscapePressed: event => { root.showWelcome(); event.accepted = true; }
        background: Rectangle {
            radius: root.corner / 2
            color: config.fieldColor
            border.width: field.activeFocus ? 2 : 1
            border.color: field.activeFocus ? config.accentColor : config.outlineColor
        }
    }
    component Action: Controls.Button {
        id: action
        property bool primary: false
        implicitHeight: root.unit * (primary ? 4 : 3)
        opacity: enabled ? 1 : 0.5
        contentItem: Text {
            text: action.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: action.primary ? config.accentTextColor : config.mutedColor
            font.family: config.fontFamily
            font.pixelSize: Number(config.bodySize)
            font.weight: action.primary ? Font.DemiBold : Font.Normal
        }
        background: Rectangle {
            radius: root.corner / 2
            color: action.primary ? config.accentColor : action.hovered ? config.fieldColor : "transparent"
            border.width: action.activeFocus ? 2 : 0
            border.color: config.textColor
        }
    }
    MouseArea { anchors.fill: parent; visible: !root.revealed; onClicked: root.reveal(); cursorShape: Qt.PointingHandCursor }
    Connections {
        target: sddm
        function onLoginFailed() {
            root.pending = false;
            root.errorText = "Sign-in failed. Check your username and password.";
            password.clear();
            password.forceActiveFocus();
        }
    }
}
