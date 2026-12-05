pragma Singleton
import QtQuick

QtObject {
    // Bound to the window's animation toggle.
    property bool motion: true
    function ms(value) { return motion ? value : 0 }

    readonly property color bg0: "#060a13"
    readonly property color bg1: "#0a1120"
    readonly property color panelTop: "#17233c"
    readonly property color panelBottom: "#0e1628"
    readonly property color raised: "#1d2b47"
    readonly property color stroke: "#22324f"
    readonly property color strokeHi: "#3d5d91"

    readonly property color ink: "#f3f8ff"
    readonly property color muted: "#a5b8d6"
    readonly property color dim: "#7289ad"

    readonly property color cyan: "#5de4ff"
    readonly property color blue: "#4f9dff"
    readonly property color violet: "#9b8cff"
    readonly property color mint: "#52f0c4"
    readonly property color amber: "#ffc85c"
    readonly property color rose: "#ff7094"

    function alpha(color, a) { return Qt.rgba(color.r, color.g, color.b, a) }
}
