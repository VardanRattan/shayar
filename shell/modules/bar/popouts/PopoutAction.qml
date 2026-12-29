import QtQuick
import qs.components

StateLayer {
    activeFocusOnTab: !disabled
    Accessible.role: Accessible.Button
    manualHoverOverride: activeFocus
    Keys.onReturnPressed: event => { if (!disabled) clicked(null); event.accepted = true; }
    Keys.onEnterPressed: event => { if (!disabled) clicked(null); event.accepted = true; }
    Keys.onSpacePressed: event => { if (!disabled) clicked(null); event.accepted = true; }
}
