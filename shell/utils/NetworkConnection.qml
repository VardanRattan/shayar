pragma Singleton
import QtQuick
import qs.services

QtObject {
    id: root

    function handleConnect(network, session, onPasswordNeeded, onResult): void {
        // NetworkManager performs the handover after credentials are available.
        root.connectToNetwork(network, session, onPasswordNeeded, onResult);
    }

    function connectToNetwork(network, session, onPasswordNeeded, onResult): void {
        if (!network)
            return;
        const requestPassword = () => {
            if (session && session.network) {
                session.network.showPasswordDialog = true;
                session.network.pendingNetwork = network;
            } else if (onPasswordNeeded) {
                onPasswordNeeded(network);
            }
        };
        const security = network.security || "";
        if (/802\.1x|eap|enterprise/i.test(security) && !Nmcli.hasSavedProfile(network.ssid)) {
            if (onResult)
                onResult({success: false, requiresSettings: true});
            return;
        }
        if (network.isSecure && !/^owe$/i.test(security) && !Nmcli.hasSavedProfile(network.ssid)) {
            requestPassword();
            return;
        }
        Nmcli.connectToNetwork(network.ssid, "", network.bssid || "", result => {
            if (result?.needsPassword && network.isSecure)
                requestPassword();
            else if (onResult)
                onResult(result);
        });
    }

    function connectWithPassword(network, password, onResult): void {
        if (network)
            Nmcli.connectToNetwork(network.ssid, password || "", network.bssid || "", onResult || null);
    }
}
