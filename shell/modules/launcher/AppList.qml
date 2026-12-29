pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Shayar.Config
import qs.components
import qs.components.containers
import qs.components.controls
import qs.services
import qs.modules.launcher.items
import qs.modules.launcher.services
import qs.modules.nexus
import Quickshell.Io

StyledListView {
    id: root

    required property SearchBar search
    required property ScreenState screenState

    property string displayText

    readonly property string requestedState: stateForText(search.text)
    readonly property string displayState: stateForText(displayText)

    function syncDisplayText(): void {
        if (screenState.launcher && requestedState === displayState)
            displayText = search.text;
    }

    function stateForText(text: string): string {
        const prefix = GlobalConfig.launcher.actionPrefix;
        if (text.startsWith(prefix + "windows "))
            return "windows";
        if (text.startsWith(prefix)) {
            for (const action of ["calc", "scheme", "variant"])
                if (text.startsWith(`${prefix}${action} `))
                    return action;

            return "actions";
        }

        if (/^\s*\d[\d.() ]*[+*/^-]\s*\d/.test(text))
            return "calc";
        return "apps";
    }

    function resultsForText(text: string): var {
        switch (stateForText(text)) {
        case "actions":
            return Actions.query(text);
        case "calc":
            return [0];
        case "scheme":
            return Schemes.query(text);
        case "variant":
            return M3Variants.query(text);
        default:
            const prefix = GlobalConfig.launcher.actionPrefix + "windows ";
            if (text.startsWith(prefix)) {
                const filter = text.slice(prefix.length).trim().toLowerCase();
                return Hypr.toplevels.values.filter(t => /^[0-9a-f]+$/i.test(t.address)
                        && (t.title + " " + t.lastIpcObject.class).toLowerCase().includes(filter))
                    .sort((a, b) => {
                        const priority = t => t === Hypr.activeToplevel ? Infinity : t.lastIpcObject.focusHistoryID;
                        return priority(a) - priority(b);
                    })
                    .map(t => {
                        const title = t.title || t.lastIpcObject.class || "";
                        const appClass = t.lastIpcObject.class || "";
                        const ws = t.lastIpcObject.workspace?.name || t.lastIpcObject.workspace?.id || "";
                        const parts = [];
                        if (ws)
                            parts.push(`WS ${ws}`);
                        if (appClass && appClass.toLowerCase() !== title.toLowerCase())
                            parts.push(appClass);
                        return {
                            name: title,
                            comment: parts.join(" · ") || "Focused window",
                            symbol: t === Hypr.activeToplevel ? "radio_button_checked" : "window",
                            run: () => Hypr.dispatch('hl.dsp.focus({ window = "address:0x' + t.address + '" })')
                        };
                    });
            }
            const apps = Apps.search(text);
            if (!text.trim())
                return apps;
            const query = text.trim().toLowerCase();
            const extras = [];
            for (const [index, page] of PageRegistry.pages.entries()) {
                if (("settings " + page.label + " " + page.description).toLowerCase().includes(query))
                    extras.push({name: page.label, comment: "Settings", symbol: page.icon,
                            run: () => WindowFactory.create(null, {initialPage: index})});
            }
            const builtIns = [
                {name: "Settings (Nexus)", comment: "Shayar action · preferences & displays", symbol: "settings",
                    run: () => WindowFactory.create()},
                {name: "Clipboard History", comment: "Shayar action · Super+V", symbol: "content_paste",
                    run: () => Quickshell.execDetached([Quickshell.env("HOME") + "/.config/shayar/scripts/shayar-cliphist"])},
                {name: "Screenshot Area", comment: "Shayar action · Print", symbol: "screenshot_region",
                    run: () => Quickshell.execDetached([Quickshell.env("HOME") + "/.config/shayar/bin/shayar-screenshot"])},
                {name: "Wallpaper Picker", comment: "Shayar action · Super+Ctrl+W", symbol: "wallpaper",
                    run: () => Quickshell.execDetached([Quickshell.env("HOME") + "/.config/shayar/bin/shayar-wallpaper"])},
                {name: "Random Wallpaper", comment: "Shayar action · shuffle collection", symbol: "shuffle",
                    run: () => Quickshell.execDetached([Quickshell.env("HOME") + "/.config/shayar/bin/shayar-wallpaper", "--random"])},
                {name: "System Updates", comment: "Shayar action · open updater in terminal", symbol: "system_update",
                    run: () => Quickshell.execDetached(["bash", "-c", '"$HOME/.config/shayar/settings/terminal.sh" -e "$HOME/.config/shayar/scripts/shayar-install-system-updates"'])},
                {name: "Toggle Status Bar", comment: "Shayar action · hide/show rail", symbol: "dock_to_left",
                    run: () => Quickshell.execDetached([Quickshell.env("HOME") + "/.config/shayar/scripts/shayar-toggle-statusbar"])},
                {name: "Lock Screen", comment: "Shayar action · Super+Shift+L", symbol: "lock",
                    run: () => Quickshell.execDetached([Quickshell.env("HOME") + "/.config/shayar/bin/shayar-power", "--lock"])},
                {name: "Utilities & Notifications", comment: "Shayar action · Super+Ctrl+N", symbol: "tune",
                    run: () => { root.screenState.utilities = !root.screenState.utilities; }}
            ];
            for (const item of builtIns) {
                if ((item.name + " " + item.comment).toLowerCase().includes(query))
                    extras.push(item);
            }
            for (const line of quickLinks.entries) {
                const [name, description, ...args] = line.split("|");
                const command = args.join("|").trim();
                if (name && command && (name + " " + description).toLowerCase().includes(query))
                    extras.push({name: name.trim(), comment: description.trim(), symbol: "link",
                            run: () => Quickshell.execDetached(["bash", "-c", command])});
            }
            return [...extras, ...apps];
        }
    }

    FileView {
        id: quickLinks
        path: Quickshell.env("HOME") + "/.quicklinks"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        property list<string> entries: []
        onLoaded: entries = text().split("\n").filter(line => line.trim() && !line.trim().startsWith("#"))
        onLoadFailed: entries = []
    }

    model: ScriptModel {
        values: root.resultsForText(root.displayText)
        onValuesChanged: root.currentIndex = 0
    }

    spacing: Tokens.spacing.small
    orientation: Qt.Vertical
    implicitHeight: (Tokens.sizes.launcher.itemHeight + spacing) * Math.min(Config.launcher.maxShown, count) - spacing

    preferredHighlightBegin: 0
    preferredHighlightEnd: height
    highlightRangeMode: ListView.ApplyRange

    highlightFollowsCurrentItem: false
    highlight: StyledRect {
        radius: 8
        topRightRadius: 8
        color: Qt.alpha(Colours.palette.m3onSurface, 0.07)

        y: root.currentItem?.y ?? 0
        implicitWidth: root.width
        implicitHeight: root.currentItem?.implicitHeight ?? 0

        StyledRect {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 2
            color: Colours.palette.m3primary
        }

        Behavior on y {
            Anim {}
        }
    }

    state: screenState.launcher ? requestedState : displayState

    onStateChanged: {
        if (state === "scheme" || state === "variant")
            Schemes.reload();
    }

    Component.onCompleted: displayText = search.text

    states: [
        State {
            name: "apps"

            PropertyChanges {
                root.delegate: appItem
            }
        },
        State {
            name: "windows"
            extend: "apps"
        },
        State {
            name: "actions"

            PropertyChanges {
                root.delegate: actionItem
            }
        },
        State {
            name: "calc"

            PropertyChanges {
                root.delegate: calcItem
            }
        },
        State {
            name: "scheme"

            PropertyChanges {
                root.delegate: schemeItem
            }
        },
        State {
            name: "variant"

            PropertyChanges {
                root.delegate: variantItem
            }
        }
    ]

    transitions: Transition {
        SequentialAnimation {
            ParallelAnimation {
                Anim {
                    target: root
                    property: "opacity"
                    from: 1
                    to: 0
                    duration: Tokens.anim.durations.small
                    easing: Tokens.anim.standardAccel
                }
                Anim {
                    target: root
                    property: "scale"
                    from: 1
                    to: 0.9
                    duration: Tokens.anim.durations.small
                    easing: Tokens.anim.standardAccel
                }
            }
            PropertyAction {
                target: root
                property: "delegate"
                value: null
            }
            ScriptAction {
                script: root.displayText = root.search.text
            }
            PropertyAction {
                target: root
                property: "delegate"
            }
            ParallelAnimation {
                Anim {
                    target: root
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Tokens.anim.durations.small
                    easing: Tokens.anim.standardDecel
                }
                Anim {
                    target: root
                    property: "scale"
                    from: 0.9
                    to: 1
                    duration: Tokens.anim.durations.small
                    easing: Tokens.anim.standardDecel
                }
            }
            PropertyAction {
                targets: [root.add, root.remove]
                property: "enabled"
                value: true
            }
        }
    }

    StyledScrollBar.vertical: StyledScrollBar {
        flickable: root
    }

    add: Transition {
        enabled: !root.state

        Anim {
            type: Anim.DefaultEffects
            property: "opacity"
            from: 0
            to: 1
        }
    }

    remove: Transition {
        enabled: !root.state

        Anim {
            type: Anim.DefaultEffects
            property: "opacity"
            from: 1
            to: 0
        }
    }

    move: Transition {
        Anim {
            property: "y"
        }
        Anim {
            type: Anim.DefaultEffects
            property: "opacity"
            to: 1
        }
    }

    addDisplaced: Transition {
        Anim {
            property: "y"
            type: Anim.StandardSmall
        }
        Anim {
            type: Anim.DefaultEffects
            property: "opacity"
            to: 1
        }
    }

    displaced: Transition {
        Anim {
            property: "y"
        }
        Anim {
            type: Anim.DefaultEffects
            property: "opacity"
            to: 1
        }
    }

    Component {
        id: appItem

        AppItem {
            screenState: root.screenState
        }
    }

    Component {
        id: actionItem

        ActionItem {
            list: root
        }
    }

    Component {
        id: calcItem

        CalcItem {
            list: root
        }
    }

    Component {
        id: schemeItem

        SchemeItem {
            list: root
        }
    }

    Component {
        id: variantItem

        VariantItem {
            list: root
        }
    }

    Connections {
        function onTextChanged() {
            root.syncDisplayText();
        }

        target: root.search
    }

    Connections {
        function onLauncherChanged() {
            root.syncDisplayText();
        }

        target: root.screenState
    }
}
