pragma Singleton
import QtQuick

QtObject {
    property bool motion: true
    property bool dark: true
    function ms(value) { return motion ? value : 0 }
    function alpha(color, a) { return Qt.rgba(color.r, color.g, color.b, a) }

    readonly property color bg0: dark ? "#121419" : "#edf0f5"
    readonly property color bg1: dark ? "#171a21" : "#f7f8fb"
    readonly property color panelTop: dark ? "#1c2029" : "#ffffff"
    readonly property color raised: dark ? "#282d39" : "#e8ecf4"
    readonly property color stroke: dark ? "#323846" : "#d6dce7"
    readonly property color strokeHi: dark ? "#596579" : "#8d99b0"
    readonly property color ink: dark ? "#f2f4f8" : "#1a2231"
    readonly property color muted: dark ? "#b1bbce" : "#4c5970"
    readonly property color dim: dark ? "#939fb6" : "#5a6880"
    readonly property color cyan: dark ? "#acb9ff" : "#3d50ab"
    readonly property color blue: dark ? "#8cb7ff" : "#26589d"
    readonly property color violet: dark ? "#c4acff" : "#6245a3"
    readonly property color mint: dark ? "#76d9b9" : "#18694f"
    readonly property color amber: dark ? "#f5c477" : "#865500"
    readonly property color rose: dark ? "#ff9bad" : "#a12947"
    readonly property color action: dark ? "#b4c0ff" : "#4054b3"
    readonly property color actionHover: dark ? "#cbd3ff" : "#344797"
    readonly property color onAction: dark ? "#172249" : "#ffffff"
}
