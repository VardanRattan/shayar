import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Shayar
import Shayar.Config
import Shayar.I18n
import Shayar.Services

Scope {
    id: root

    readonly property list<var> warnLevels: [...GlobalConfig.general.battery.warnLevels.values].sort((a, b) => a.level - b.level)
    property real lastPercentage: 100

    Process {
        id: powerProfileProcess
        command: ["shayar-battery-profile"]
    }

    function handleBatteryWarnings(): void {
        const p = UPower.displayDevice.percentage * 100;

        if (!UPower.onBattery) {
            root.lastPercentage = p;
            return;
        }

        if (root.lastPercentage >= 0) {
            for (const level of root.warnLevels) {
                if (p <= level.level && root.lastPercentage > level.level) {
                    Toaster.toast(Tr.trMarked(level.title ?? qsTr("Battery warning")), Tr.trMarked(level.message ?? qsTr("Battery level is low")), level.icon ?? "battery_android_alert", level.critical ? Toast.Error : Toast.Warning);
                    break;
                }
            }
        }

        if (!hibernateTimer.running && GlobalConfig.general.battery.criticalLevel > 0 && p <= GlobalConfig.general.battery.criticalLevel) {
            Toaster.toast(qsTr("Shutting down in 5 seconds"), qsTr("Battery critical: shutting down to prevent data loss"), "battery_android_alert", Toast.Error);
            hibernateTimer.start();
        }

        root.lastPercentage = p;
    }

    Connections {
        function onOnBatteryChanged(): void {
            if (!UPower.displayDevice.ready)
                return;

            if (UPower.onBattery) {
                if (GlobalConfig.utilities.toasts.chargingChanged)
                    Toaster.toast(qsTr("Charger unplugged"), qsTr("Battery saver profile active"), "power_off");
                powerProfileProcess.command = ["shayar-battery-profile", "--battery"];
                powerProfileProcess.running = true;
                root.handleBatteryWarnings();
            } else {
                hibernateTimer.stop();
                if (GlobalConfig.utilities.toasts.chargingChanged)
                    Toaster.toast(qsTr("Charger plugged in"), qsTr("AC performance profile active"), "power");
                powerProfileProcess.command = ["shayar-battery-profile", "--ac"];
                powerProfileProcess.running = true;
                root.lastPercentage = 100;
            }
        }

        target: UPower
    }

    Connections {
        function onReadyChanged(): void {
            if (!UPower.displayDevice.ready)
                return;
            root.handleBatteryWarnings();
        }

        target: UPower.displayDevice
    }

    Connections {
        function onPercentageChanged(): void {
            if (!UPower.displayDevice.ready)
                return;
            root.handleBatteryWarnings();
        }

        target: UPower.displayDevice
    }

    Timer {
        id: hibernateTimer

        interval: 5000
        onTriggered: {
            const battery = UPower.displayDevice;
            const threshold = GlobalConfig.general.battery.criticalLevel;
            if (UPower.onBattery && battery.ready && threshold > 0 && battery.percentage * 100 <= threshold)
                SessionManager.poweroff();
        }
    }
}
