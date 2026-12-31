pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Shayar.Config
import qs.components.controls
import qs.services
import qs.modules.launcher.items

PathView {
    id: root

    required property SearchBar search
    required property var screenState
    required property var panels
    required property var content

    readonly property int availableWidth: {
        const screen = (QsWindow.window as QsWindow)?.screen;
        if (!screen)
            return 0;

        // Screen width - 4x outer rounding - 2x max side thickness (cause centered)
        const barMargins = Math.max(Config.border.thickness, panels.bar.implicitWidth);
        let outerMargins = 0;
        if (panels.popouts.hasCurrent && panels.popouts.currentCenter + panels.popouts.nonAnimHeight / 2 > screen.height - content.implicitHeight - Config.border.thickness * 2)
            outerMargins = panels.popouts.nonAnimWidth;
        if (panels.utilities.shouldBeActive && panels.utilities.implicitWidth > outerMargins)
            outerMargins = panels.utilities.implicitWidth;
        return Math.max(0, screen.width - Config.border.rounding * 4 - (barMargins + outerMargins) * 2);
    }

    // Keep the selected image and its neighbours visible on narrow outputs.
    readonly property int itemWidth: Math.min(Tokens.sizes.launcher.wallpaperWidth * 0.8 + Tokens.padding.medium * 2, Math.floor(availableWidth / 3))
    readonly property int numItems: {
        if (itemWidth <= 0)
            return 0;

        const maxItemsOnScreen = Math.floor(availableWidth / itemWidth);
        const visible = Math.min(maxItemsOnScreen, Config.launcher.maxWallpapers, scriptModel.values.length);

        if (visible === 2)
            return 1;
        if (visible > 1 && visible % 2 === 0)
            return visible - 1;
        return visible;
    }

    model: ScriptModel {
        id: scriptModel

        readonly property string search: root.search.text.split(" ").slice(1).join(" ")

        values: {
            const list = Wallpapers.query(search);
            const hasFull = list.some(w => w.relativePath === "default.png");
            const hasCompact = list.some(w => w.relativePath === "default-1376x768.png");
            if (!hasFull || !hasCompact)
                return list;
            // Show one best-fit entry for the OG wallpaper while keeping both files on disk.
            const screen = (QsWindow.window as QsWindow)?.screen;
            const drop = (screen && screen.width <= 1440) ? "default.png" : "default-1376x768.png";
            return list.filter(w => w.relativePath !== drop);
        }
        onValuesChanged: root.currentIndex = search ? 0 : root.selectedIndex()
    }

    function selectedIndex(): int {
        const path = Wallpapers.actualCurrent;
        const exact = scriptModel.values.findIndex(w => w.path === path);
        if (exact >= 0)
            return exact;
        // The wallpaper script resolves symlinks in the linked config directory.
        return Math.max(0, scriptModel.values.findIndex(w => path.endsWith("/" + w.relativePath)));
    }

    function step(direction: int): void {
        if (count < 2)
            return;
        currentIndex = (currentIndex + direction + count) % count;
        Wallpapers.setWallpaper(scriptModel.values[currentIndex].path, true);
    }

    Component.onCompleted: currentIndex = selectedIndex()
    Component.onDestruction: Wallpapers.stopPreview()

    onCurrentItemChanged: {
        if (currentItem)
            Wallpapers.preview((currentItem as WallpaperItem).modelData.path);
    }

    implicitWidth: Math.min(numItems, count) * itemWidth
    pathItemCount: numItems
    cacheItemCount: 4

    snapMode: PathView.SnapToItem
    preferredHighlightBegin: 0.5
    preferredHighlightEnd: 0.5
    highlightRangeMode: PathView.StrictlyEnforceRange

    delegate: WallpaperItem {
        screenState: root.screenState
        previewWidth: Math.min(Tokens.sizes.launcher.wallpaperWidth, root.itemWidth / 0.8 - Tokens.padding.medium * 2)
    }

    path: Path {
        startY: root.height / 2

        PathAttribute {
            name: "z"
            value: 0
        }
        PathLine {
            x: root.width / 2
            relativeY: 0
        }
        PathAttribute {
            name: "z"
            value: 1
        }
        PathLine {
            x: root.width
            relativeY: 0
        }
    }

    CustomMouseArea {
        function onWheel(event: WheelEvent): void {
            if (event.angleDelta.y > 0)
                root.step(-1);
            else if (event.angleDelta.y < 0)
                root.step(1);
        }

        anchors.fill: parent
    }
}
