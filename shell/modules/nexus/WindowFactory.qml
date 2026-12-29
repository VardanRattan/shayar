pragma Singleton

import QtQuick
import Quickshell
import Shayar.Config
import Shayar.I18n
import qs.components
import qs.services
import qs.modules.nexus

Singleton {
    id: root

    function openDisplays(): void {
        create(null, {initialPage: PageRegistry.indexFor("displays")});
    }

    function create(parent: Item, props: var): void {
        nexusComp.createObject(parent ?? dummy, props);
    }

    QtObject {
        id: dummy
    }

    Component {
        id: nexusComp

        FloatingWindow {
            id: win
            property int initialPage

            color: Colours.tPalette.m3surface
            surfaceFormat.opaque: false

            onVisibleChanged: {
                if (!visible)
                    destroy();
            }

            implicitWidth: nexus.implicitWidth
            implicitHeight: nexus.implicitHeight

            minimumSize.width: contentItem.Tokens.sizes.nexus.minWidth
            minimumSize.height: contentItem.Tokens.sizes.nexus.minHeight

            contentItem.Config.screen: screen.name
            contentItem.Tokens.screen: screen.name

            title: Tr.tr("Shayar — %1").arg(PageRegistry.pages[nexus.nState.currentPageIdx].label)

            Nexus {
                id: nexus

                anchors.fill: parent
                nState.screen: win.screen
                nState.isWindow: true
                nState.currentPageIdx: win.initialPage
                onClose: win.destroy()
            }

            Behavior on color {
                CAnim {}
            }
        }
    }
}
