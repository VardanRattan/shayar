pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Shayar.Config
import qs.components
import qs.components.controls
import qs.services
import qs.utils

ColumnLayout {
    id: root
    required property PopoutState popouts
    property var network: null
    property bool busy: false
    property int requestId: 0
    property string errorText
    readonly property bool shouldBeVisible: popouts.currentName === "wirelesspassword"
    implicitWidth: Tokens.sizes.bar.networkWidth
    spacing: Tokens.spacing.medium

    function closeDialog(): void {
        requestId++;
        password.clear();
        root.popouts.wifiNetwork = null;
        root.popouts.currentName = "network";
    }
    function connectNetwork(): void {
        if (busy || !network || !password.text || !Nmcli.wifiEnabled)
            return;
        const attempt = ++requestId;
        busy = true;
        errorText = "";
        NetworkConnection.connectWithPassword(network, password.text, result => {
            if (!root || root.requestId !== attempt)
                return;
            busy = false;
            password.clear();
            if (result?.success)
                closeDialog();
            else {
                errorText = qsTr("Could not connect. Check the password or open network settings.");
                password.forceActiveFocus();
            }
        });
    }
    Connections {
        target: Nmcli
        function onWifiEnabledChanged(): void {
            if (!Nmcli.wifiEnabled) {
                root.requestId++;
                root.busy = false;
                password.clear();
            }
        }
    }
    Keys.onEscapePressed: closeDialog()
    PanelHeading { Layout.fillWidth: true; title: qsTr("Connect to Wi-Fi"); icon: "wifi" }
    StyledText {
        Layout.fillWidth: true
        text: root.network?.ssid ?? qsTr("Network unavailable")
        textFormat: Text.PlainText
        wrapMode: Text.WrapAnywhere
    }
    StyledTextField {
        id: password
        Layout.fillWidth: true
        placeholderText: qsTr("Password")
        echoMode: TextInput.Password
        enabled: !root.busy && Nmcli.wifiEnabled && !!root.network
        Accessible.name: qsTr("Wi-Fi password")
        onAccepted: root.connectNetwork()
        Component.onCompleted: Qt.callLater(() => password.forceActiveFocus())
    }
    StyledText {
        Layout.fillWidth: true
        visible: !!root.errorText || !Nmcli.wifiEnabled
        text: !Nmcli.wifiEnabled ? qsTr("Wi-Fi is turned off") : root.errorText
        wrapMode: Text.WordWrap
        color: Colours.palette.m3error
    }
    RowLayout {
        IconTextButton { text: qsTr("Cancel"); icon: "close"; onClicked: root.closeDialog() }
        IconTextButton {
            Layout.fillWidth: true
            text: root.busy ? qsTr("Connecting…") : qsTr("Connect")
            icon: "wifi"
            enabled: !root.busy && !!password.text && Nmcli.wifiEnabled && !!root.network
            onClicked: root.connectNetwork()
        }
    }
}
