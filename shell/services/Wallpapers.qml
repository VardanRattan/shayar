pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Shayar.Config
import Shayar.Models
import qs.services
import qs.utils

Searcher {
    id: root

    readonly property string currentNamePath: `${Paths.state}/wallpaper/path.txt`
    readonly property string fallback: Quickshell.shellPath("assets/wallpaper.webp")

    property bool showPreview: false
    readonly property string current: showPreview ? previewPath : actualCurrent
    property string previewPath
    property string actualCurrent
    property string lastAppliedPath
    property string pendingPath
    property bool pendingInstant
    property bool pendingForce
    property string pendingCommitPath

    function getCategoryFor(w: FileSystemEntry): string {
        let category = w.parentDir.slice(Paths.wallsdir.length + 1);
        if (category.includes("/"))
            category = category.slice(0, category.indexOf("/"));
        return category;
    }

    function setRandom(): void {
        Quickshell.execDetached(["shayar-wallpaper", "--random"]);
    }

    function setWallpaper(path: string, instant = false): void {
        if (instant) {
            pendingPath = path;
            pendingInstant = true;
            pendingForce = false;
            pendingCommitPath = path;
            commitTimer.restart();
            preview(path);
        } else {
            commitTimer.stop();
            pendingCommitPath = "";
            pendingPath = path;
            pendingInstant = false;
            pendingForce = false;
        }
        applyNext();
    }

    function commitPending(): void {
        commitTimer.stop();
        if (!pendingCommitPath)
            return;
        const path = pendingCommitPath;
        pendingCommitPath = "";
        pendingPath = path;
        pendingInstant = false;
        pendingForce = true;
        applyNext();
    }

    function applyNext(): void {
        if (applyProc.running || !pendingPath)
            return;
        const path = pendingPath;
        const livePreview = pendingInstant;
        const force = pendingForce;
        pendingPath = "";
        pendingForce = false;
        const current = lastAppliedPath || actualCurrent;
        if (force || path !== current) {
            lastAppliedPath = path;
            applyProc.exec(["shayar-wallpaper", path, ...(livePreview ? ["--preview-live"] : ["--instant"])]);
        }
    }

    function preview(path: string): void {
        previewPath = path;
        showPreview = true;
        if (Colours.scheme === "dynamic" && !getPreviewColoursProc.running)
            getPreviewColoursProc.exec(["shayar-scheme", "preview", path]);
    }

    function stopPreview(): void {
        showPreview = false;
        Colours.showPreview = false;
        commitPending();
    }

    list: wallpapers.entries
    key: "relativePath"
    useFuzzy: GlobalConfig.launcher.useFuzzy.wallpapers
    extraOpts: useFuzzy ? ({}) : ({
            forward: false
        })

    IpcHandler {
        function open(): void {
            const state = ShellState.forActive();
            if (!state || !GlobalConfig.launcher.enabled || Hypr.hasFullscreenWindow(Hypr.focusedMonitor))
                return;
            state.launcherRequest = `${GlobalConfig.launcher.actionPrefix}wallpaper `;
            state.launcher = true;
        }

        function get(): string {
            return root.actualCurrent;
        }

        function set(path: string): void {
            root.setWallpaper(path);
        }

        function list(): string {
            return root.list.map(w => w.path).join("\n");
        }

        target: "wallpaper"
    }

    FileView {
        path: root.currentNamePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const wall = text().trim();
            if (wall) {
                root.actualCurrent = wall;
                if (!applyProc.running)
                    root.lastAppliedPath = wall;
            } else {
                root.setWallpaper(root.fallback);
            }
        }
        onLoadFailed: {
            root.setWallpaper(root.fallback);
        }
    }

    FileSystemModel {
        id: wallpapers

        recursive: true
        path: Paths.wallsdir
        filter: FileSystemModel.Images | FileSystemModel.Videos
    }

    Timer {
        id: commitTimer
        interval: 300
        onTriggered: root.commitPending()
    }

    Process {
        id: applyProc
        onExited: code => {
            if (code !== 0) {
                if (root.lastAppliedPath === command[1])
                    root.lastAppliedPath = "";
                console.warn("Wallpaper change failed:", command[1]);
            }
            Qt.callLater(root.applyNext);
        }
    }

    Process {
        id: getPreviewColoursProc

        onExited: {
            if (root.showPreview && command[2] !== root.previewPath)
                Qt.callLater(root.preview, root.previewPath);
        }
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.showPreview || getPreviewColoursProc.command[2] !== root.previewPath || !text)
                    return;
                Colours.load(text, true);
                Colours.showPreview = true;
            }
        }
    }
}
