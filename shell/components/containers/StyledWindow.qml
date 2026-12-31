import Quickshell
import Quickshell.Wayland
import Shayar.Config

// qmllint disable uncreatable-type
PanelWindow {
    // qmllint enable uncreatable-type
    required property string name

    WlrLayershell.namespace: `${Quickshell.env("SHAYAR_PROFILE") || "shayar"}-${name}`
    color: "transparent"

    contentItem.Config.screen: screen.name
    contentItem.Tokens.screen: screen.name
}
