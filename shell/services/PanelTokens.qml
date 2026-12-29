pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

FileView {

    property var values: ({})

    function color(role: string, palette: var, tonalPalette: var): color {
        switch (role) {
        case "surface":
            return tonalPalette.m3surfaceContainer;
        case "focus":
            return palette.m3primary;
        case "selected":
            return palette.m3primaryContainer;
        case "destructive":
            return palette.m3error;
        case "hairline":
            return palette.m3outlineVariant;
        default:
            return palette.m3onSurface;
        }
    }

    path: `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/shayar/themes/quickshell-tokens.json`
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
        try {
            values = JSON.parse(text());
        } catch (error) {
            console.warn("Invalid Shayar panel tokens:", error);
        }
    }
}
