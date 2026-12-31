#!/usr/bin/env bash
# Add counters to a throwaway shell copy. No test IPC is shipped.
set -euo pipefail
stage=$(realpath -e "${1:?supply staged root}")
testdir=$(realpath "$(dirname "$0")")
tmp=$(mktemp -d /tmp/shayar-lean.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
cp -a "$stage" "$tmp/stage"
qml=$tmp/stage/etc/xdg/quickshell/shayar
python - "$qml" <<'PY'
from pathlib import Path
import sys
root = Path(sys.argv[1])
for module in ("nexus/Nexus", "background/Visualiser", "dashboard/Performance", "dashboard/Media",
               "dashboard/media/CoverVisualiser", "dashboard/media/Details", "dashboard/dash/Media"):
    p = root / "modules" / (module + ".qml")
    marker = "    id: root"
    assert marker in p.read_text()
    probe = """
    readonly property double probeStart: Date.now()
    readonly property QtObject probe: QtObject {
        Component.onCompleted: console.log("shayarProbe opened MODULE")
        Component.onDestruction: console.log("shayarProbe closed MODULE", Date.now() - root.probeStart, "ms")
    }""".replace("MODULE", module)
    p.write_text(p.read_text().replace(marker, marker + probe, 1))
p = root / "modules/dashboard/Content.qml"
s = p.read_text().replace("import QtQuick\n", "import QtQuick\nimport Quickshell.Io\n", 1)
s = s.replace("    id: root", """    id: root
    IpcHandler {
        target: "testTabs"
        function select(index: int): void { root.screenState.dashboardTab = index; }
        function panes(): string {
            const result = [];
            for (let i = 0; i < repeater.count; i++) {
                const pane = repeater.itemAt(i);
                if (pane.active)
                    result.push(i);
            }
            return JSON.stringify(result);
        }
    }""", 1)
p.write_text(s)
p = root / "services/Nmcli.qml"
s = p.read_text().replace('    function refreshOnConnectionChange(): void {', '''    property int refreshCount: 0
    function refreshOnConnectionChange(): void {
        refreshCount++;''')
p.write_text(s)
p = root / "services/Weather.qml"
s = p.read_text().replace("GlobalConfig.services.weatherLocation", "testCity").replace("Requests.get(", "fixtureGet(")
s = s.replace("    property string city", '''    property string testCity: "Fixture"
    property int requests: 0
    property var respond
    function fixtureGet(url, success, failure, headers) {
        if (url.includes("geocoding-api")) {
            requests++;
            respond = success;
        }
    }
    property string city''', 1)
p.write_text(s)
p = root / "shell.qml"
s = p.read_text().replace("import QtQuick", "import QtQuick\nimport Quickshell.Io")
p.write_text(s.rstrip()[:-1]+"""
    IpcHandler {
        target: "shayarTest"

        function launcherCommands(): string {
            return JSON.stringify(GlobalConfig.launcher.actions.values.map(action => Array.from(action.command)));
        }

        function weather(): bool {
            Weather.reload();
            Weather.reload();
            if (Weather.requests !== 1)
                return false;
            Weather.respond("{}");
            Weather.reload();
            if (Weather.requests !== 1)
                return false;
            Weather.retryCityAfter = 0;
            Weather.reload();
            Weather.respond(JSON.stringify({results: [{latitude: 1, longitude: 2, name: "Fixture"}]}));
            Weather.reload();
            return Weather.requests === 2 && Weather.loc === "1,2";
        }

        function stats(): string {
            return JSON.stringify({
                background: GlobalConfig.background.enabled,
                resourceInterval: GlobalConfig.dashboard.resourceUpdateInterval,
                history: Notifs.list.length,
                activeAges: Notifs.list.filter(n => n.timeStrTimer?.running).length,
                sharedAge: Notifs.ageClock?.running ?? false,
                expiry: Notifs.list.filter(n => n.timer.running).length,
                restored: Notifs.list.filter(n => n.ageMins >= 60).length,
                network: Nmcli.refreshCount
            });
        }
    }
}
""")
PY
SHAYAR_PROBE=${2:-current} bash "$testdir/standalone.sh" "$tmp/stage"
