#!/usr/bin/env python3
"""Exercise service regressions with Quickshell and fake command results."""

import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]


def block(source, marker):
    start = source.index(marker)
    opening = source.index("{", start)
    depth = 1
    quote = None
    index = opening + 1
    while depth:
        char = source[index]
        if quote:
            if char == "\\":
                index += 2
                continue
            if char == quote:
                quote = None
        elif char in "\"'`":
            quote = char
        elif char == "{":
            depth += 1
        elif char == "}":
            depth -= 1
        index += 1
    return source[start:index]


nmcli = (REPO / "shell/services/Nmcli.qml").read_text()
wallpapers = (REPO / "shell/services/Wallpapers.qml").read_text()
registry = (REPO / "shell/modules/nexus/PageRegistry.qml").read_text()
functions = "\n".join(
    block(nmcli, "function " + name + "(")
    for name in ("setAutoconnect", "addHiddenNetwork", "connectWireless", "afterDelay", "isConnectionCommand", "indexSavedProfiles", "indexNetworks", "findNetwork", "hasSavedProfile", "topNetworks")
)
functions += "\n" + block((REPO / "shell/services/Notifs.qml").read_text(), "function groupNotifications(")
functions += "\n" + block(nmcli, "Component {\n        id: delayedAction")
functions += "\n" + block(wallpapers, "function applyNext(")
functions += "\n" + block(registry, "function indexFor(")
exit_handler = block(wallpapers[wallpapers.index("id: applyProc"):], "onExited: code =>")
functions += "\nfunction wallpaperExited(code) " + exit_handler[exit_handler.index("{"):]

fixture = """import QtQuick
import Quickshell
import Quickshell.Services.Notifications
ShellRoot {
    id: root
    property var calls: []
    property var pages: [{key: "audio"}, {key: "network"}, {key: "displays"}]
    property bool profileExists: false
    property bool failConnection: false
    property bool deferred: false
    property var pendingConnection: null
    property string lc: "service-test"
    property string nmcliCommandConnection: "connection"
    property string nmcliCommandDevice: "device"
    property string nmcliCommandWifi: "wifi"
    property string connectionParamPassword: "password"
    property string connectionParamType: "type"
    property string connectionParamConName: "con-name"
    property string connectionParamIfname: "ifname"
    property string connectionParamSsid: "ssid"
    property string connectionParamHidden: "hidden"
    property string deviceTypeWifi: "wifi"
    property string securityKeyMgmt: "802-11-wireless-security.key-mgmt"
    property string keyMgmtWpaPsk: "wpa-psk"
    property string securityPsk: "802-11-wireless-security.psk"
    property string lastAppliedPath: ""
    property string actualCurrent: "/current"
    property string pendingPath: ""
    property bool pendingInstant: false
    property bool pendingForce: false
    property var command: []
    property list<string> savedConnections: [" Cafe profile "]
    property list<string> savedConnectionSsids: ["CAFE"]
    readonly property var savedProfileIndex: indexSavedProfiles(savedConnections, savedConnectionSsids)
    property var active: null
    property list<QtObject> networks: [accessA, accessB, accessC]
    readonly property var networksBySsid: indexNetworks(networks)
    QtObject { id: accessA; property string ssid: "Cafe"; property bool active: false; property int strength: 80 }
    QtObject { id: accessB; property string ssid: "Other"; property bool active: true; property int strength: 20 }
    QtObject { id: accessC; property string ssid: "Cafe"; property bool active: false; property int strength: 80 }
    property list<QtObject> notificationItems: [notificationA, notificationB]
    readonly property var notificationGroups: groupNotifications(notificationItems)
    QtObject {
        id: notificationA
        property string appName: "Messages"
        property bool closed: false
        property string image: "image"
        property string appIcon: "messages"
        property int urgency: NotificationUrgency.Normal
    }
    QtObject {
        id: notificationB
        property string appName: "Messages"
        property bool closed: false
        property string image: ""
        property string appIcon: ""
        property int urgency: NotificationUrgency.Critical
    }
    property int activated: 0
    property int wallpaperAttempts: 0
    property double delayStarted: 0

    function require(condition, message) {
        if (!condition)
            throw new Error(message);
    }
    function executeCommand(args, callback) {
        calls = calls.concat([args]);
        const success = args[1] === "show" ? profileExists : !failConnection;
        if (callback)
            callback({success: success, error: success ? "" : "fixture failure"});
    }
    function loadSavedConnections(callback) { callback(); }
    function activateConnection(name, callback) { activated++; }
    Timer { id: connectionCheckTimer }
    Timer { id: immediateCheckTimer; property int checkCount: 0 }
    QtObject {
        id: applyProc
        property bool running: false
        function exec(args) { root.command = args; root.wallpaperAttempts++; }
    }
    FUNCTIONS
    Component.onCompleted: {
        require(hasSavedProfile(" cafe ") && hasSavedProfile("Cafe Profile"), "saved-profile normalization changed");
        require(!hasSavedProfile("new"), "unknown saved profile accepted");
        savedConnectionSsids.push("new");
        require(hasSavedProfile("new"), "saved-profile index did not track list mutation");
        require(findNetwork("Cafe") === accessA && findNetwork("missing") === null, "network index changed first-match behavior");
        accessA.ssid = "Renamed";
        require(findNetwork("Renamed") === accessA && findNetwork("Cafe") === accessC, "network index did not track SSID change");
        const selected = topNetworks(2);
        require(selected.length === 2 && selected[0] === accessB && selected[1] === accessA, "bounded ranking order changed");
        require(topNetworks(0).length === 0 && networks.length === 3, "bounded selection mutated its source");
        require(notificationGroups.get("Messages").active.length === 2, "notification groups missing items");
        require(notificationGroups.get("Messages").urgency === NotificationUrgency.Critical, "notification urgency changed");
        notificationB.closed = true;
        require(notificationGroups.get("Messages").active.length === 1, "notification group did not track closed state");
        require(notificationGroups.get("Messages").urgency === NotificationUrgency.Normal, "notification urgency did not update");
        notificationA.appName = "Renamed";
        require(notificationGroups.get("Renamed").image === "image", "notification metadata or rename lost");
        require(notificationGroups.get("Messages").all.length === 1 && notificationGroups.get("Messages").active.length === 0, "closed notification history lost");
        require(!isConnectionCommand(["nmcli", "device", "wifi", "list"]), "scan treated as a connection attempt");
        require(!isConnectionCommand(["nmcli", "connection", "modify", "Cafe"]), "profile edit treated as a connection attempt");
        require(isConnectionCommand(["nmcli", "device", "wifi", "connect", "Cafe"]), "Wi-Fi activation not recognized");
        require(isConnectionCommand(["connection", "up", "Cafe"]), "saved-profile activation not recognized");
        setAutoconnect("Cafe", false, null);
        require(JSON.stringify(calls[0]) === JSON.stringify(["connection", "modify", "Cafe", "connection.autoconnect", "no"]), "autoconnect changed credentials");
        calls = [];
        profileExists = true;
        let rejected = false;
        addHiddenNetwork("Cafe", "sample", "wpa-psk", true, result => rejected = !result.success);
        require(rejected && calls.length === 1 && activated === 0, "existing profile was replaced");
        calls = [];
        profileExists = false;
        addHiddenNetwork("New network", "sample", "wpa-psk", true, null);
        require(calls.length === 2 && activated === 1 && calls[1][1] === "add", "new hidden network failed");
        require(indexFor("network") === 1 && indexFor("displays") === 2 && indexFor("missing") === 0, "settings routing uses page positions");
        pendingPath = "/image";
        applyNext();
        wallpaperExited(1);
        require(lastAppliedPath === "", "failed wallpaper remained marked applied");
        pendingPath = "/image";
        applyNext();
        require(wallpaperAttempts === 2, "failed wallpaper cannot be retried");
        calls = [];
        failConnection = true;
        connectWireless("Cafe", "sample", "aa:bb:cc:dd:ee:ff", () => {});
        pendingConnection = null;
        delayStarted = Date.now();
        afterDelay(() => {
            require(Date.now() - delayStarted >= 70, "delay executed immediately");
            deferred = true;
        }, 80);
        require(!deferred, "delay executed synchronously");
    }
    Timer {
        interval: 1200
        running: true
        onTriggered: {
            require(root.deferred, "delayed action never executed");
            require(root.calls.length === 1, "cancelled request retried");
            console.log("PASS_SERVICE_REGRESSIONS");
            Qt.quit();
        }
    }
}
""".replace("FUNCTIONS", functions)

with tempfile.TemporaryDirectory(prefix="shayar-services-") as directory:
    path = Path(directory)
    (path / "shell.qml").write_text(fixture)
    result = subprocess.run(
        [shutil.which("qs"), "-p", directory],
        capture_output=True,
        text=True,
        timeout=8,
        env=os.environ | {
            "QT_QPA_PLATFORM": "offscreen",
            "QT_QUICK_BACKEND": "software",
            "DBUS_SESSION_BUS_ADDRESS": "unix:path=/nonexistent",
            "DBUS_SYSTEM_BUS_ADDRESS": "unix:path=/nonexistent",
        },
    )
    log = result.stdout + result.stderr
    assert "PASS_SERVICE_REGRESSIONS" in log, log
    assert not re.search(r"TypeError|ReferenceError|Error:|Failed to load", log), log
print("PASS notification and network index reactivity, bounded ranking, credentials, delayed retries, wallpaper retry and settings routing")
