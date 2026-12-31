import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.UPower
import Shayar.Config
import Shayar.I18n
import Shayar.Services
import qs.components
import qs.services
import qs.modules.dashboard.performance

Item {
    id: root

    required property bool selected

    // Live RTX GPU wattage & per-core CPU telemetry (strictly gated to while Performance tab is open).
    property string gpuPowerText: ""
    property var prevCoreTotals: []
    property var prevCoreIdles: []
    property var coreUsages: []

    Timer {
        running: root.selected && root.Config.dashboard.performance.showGpu && Gpu.type !== GpuType.None
        interval: 2500
        triggeredOnStart: true
        repeat: true
        onTriggered: if (!gpuPowerProc.running) gpuPowerProc.running = true
    }

    Process {
        id: gpuPowerProc
        command: ["nvidia-smi", "--query-gpu=power.draw", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseFloat(text.trim());
                root.gpuPowerText = isNaN(v) ? "" : `${v.toFixed(1)} W`;
            }
        }
    }

    Timer {
        running: root.selected && root.Config.dashboard.performance.showCpu
        interval: 2000
        triggeredOnStart: true
        repeat: true
        onTriggered: procStatFile.reload()
    }

    FileView {
        id: procStatFile
        path: "/proc/stat"
        printErrors: false
        onLoaded: {
            const lines = text().split("\n").filter(l => /^cpu\d+\s/.test(l));
            const totals = [];
            const idles = [];
            const usages = [];
            for (let i = 0; i < lines.length; i++) {
                const parts = lines[i].trim().split(/\s+/).slice(1).map(Number);
                const idle = (parts[3] || 0) + (parts[4] || 0);
                const total = parts.reduce((a, b) => a + (b || 0), 0);
                totals.push(total);
                idles.push(idle);
                if (i < root.prevCoreTotals.length) {
                    const dt = total - root.prevCoreTotals[i];
                    const di = idle - root.prevCoreIdles[i];
                    usages.push(dt > 0 ? Math.max(0, Math.min(1, (dt - di) / dt)) : 0);
                }
            }
            root.prevCoreTotals = totals;
            root.prevCoreIdles = idles;
            if (usages.length === lines.length)
                root.coreUsages = usages;
        }
    }

    implicitWidth: placeholder.active ? Tokens.sizes.dashboard.perfPlaceholderWidth : content.implicitWidth
    implicitHeight: placeholder.active ? placeholder.implicitHeight + Tokens.padding.extraLarge * 2 : content.implicitHeight

    Loader {
        id: placeholder

        anchors.centerIn: parent
        active: !Config.dashboard.performance.showCpu && !(Config.dashboard.performance.showGpu && Gpu.type !== GpuType.None) && !Config.dashboard.performance.showMemory && !Config.dashboard.performance.showStorage && !Config.dashboard.performance.showNetwork && !(UPower.displayDevice.isLaptopBattery && Config.dashboard.performance.showBattery)
        asynchronous: true

        sourceComponent: ColumnLayout {
            spacing: Tokens.spacing.medium

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                text: "tune"
                fontStyle: Tokens.font.icon.builders.extraLarge.scale(2).build()
                color: Colours.palette.m3onSurfaceVariant
            }

            StyledText {
                Layout.topMargin: -Tokens.spacing.small
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("No widgets enabled")
                font: Tokens.font.title.large
                color: Colours.palette.m3onSurface
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("Enable widgets in the dashboard settings")
                font: Tokens.font.body.small
                color: Colours.palette.m3onSurfaceVariant
            }
        }
    }

    RowLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Tokens.spacing.medium
        visible: !placeholder.active

        ColumnLayout {
            id: mainColumn

            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            RowLayout {
                spacing: Tokens.spacing.medium
                visible: cpuCard.active || gpuCard.active

                WrappedLoader {
                    id: cpuCard

                    active: Config.dashboard.performance.showCpu

                    sourceComponent: HeroCard {
                        icon: "memory"
                        label: Tr.tr("CPU")
                        subLabel: Cpu.name
                        usage: Cpu.percentage
                        temperature: Cpu.temperature
                        coreUsages: root.coreUsages
                        accent: Colours.palette.m3primary

                        ServiceRef {
                            service: Cpu
                        }
                    }
                }

                WrappedLoader {
                    id: gpuCard

                    active: Config.dashboard.performance.showGpu && Gpu.type !== GpuType.None

                    sourceComponent: HeroCard {
                        icon: "desktop_windows"
                        label: Tr.tr("GPU")
                        subLabel: Gpu.name || (Gpu.detecting ? Tr.tr("Detecting GPU...") : Tr.trCtx("None", "GPU name"))
                        usage: Gpu.percentage
                        temperature: Gpu.temperature
                        powerText: root.gpuPowerText
                        accent: Colours.palette.m3secondary

                        // Transitions can briefly instantiate this panel off screen.
                        Loader {
                            active: root.selected
                            sourceComponent: ServiceRef {
                                service: Gpu
                            }
                        }
                    }
                }
            }

            RowLayout {
                spacing: Tokens.spacing.medium
                visible: storageCard.active || networkCard.active || memoryCard.active

                WrappedLoader {
                    id: storageCard

                    active: Config.dashboard.performance.showStorage
                    sourceComponent: StorageCard {}
                }

                WrappedLoader {
                    id: networkCard

                    active: Config.dashboard.performance.showNetwork
                    sourceComponent: NetworkCard {}
                }

                WrappedLoader {
                    id: memoryCard

                    active: Config.dashboard.performance.showMemory
                    sourceComponent: MemoryCard {}
                }
            }
        }

        WrappedLoader {
            Layout.fillWidth: false
            active: UPower.displayDevice.isLaptopBattery && Config.dashboard.performance.showBattery
            sourceComponent: BatteryTank {}
        }
    }

    component WrappedLoader: Loader {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: active
    }
}
