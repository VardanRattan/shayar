import QtQuick

QtObject {
    property var wifiNetwork: null
    property string currentName
    property bool hasCurrent

    signal detachRequested(mode: string)
}
