pragma Singleton
import QtQuick

QtObject {
    id: theme
    property bool motion: true
    property bool dark: true
    property real lightness: dark ? 0 : 1
    Behavior on lightness {
        enabled: theme.motion
        NumberAnimation { duration: 420; easing.type: Easing.InOutCubic }
    }

    function ms(value) { return motion ? value : 0 }
    function alpha(color, a) { return Qt.rgba(color.r, color.g, color.b, a) }
    function mix(a, b) {
        const x = Qt.color(a)
        const y = Qt.color(b)
        const t = lightness
        return Qt.rgba(x.r + (y.r - x.r) * t, x.g + (y.g - x.g) * t, x.b + (y.b - x.b) * t, 1)
    }

    readonly property color bg0: mix("#080d1b", "#e5effc")
    readonly property color bg1: mix("#131d35", "#f3f7ff")
    readonly property color panelTop: mix("#1b2a4a", "#ffffff")
    readonly property color raised: mix("#26375a", "#dce9fa")
    readonly property color stroke: mix("#3d5076", "#aebfdb")
    readonly property color strokeHi: mix("#7399cb", "#6e83ae")
    readonly property color ink: mix("#f4f8ff", "#111f37")
    readonly property color muted: mix("#c0cce5", "#405473")
    readonly property color dim: mix("#a2b5d4", "#526588")
    readonly property color cyan: mix("#8dedff", "#086e98")
    readonly property color blue: mix("#86afff", "#234fa1")
    readonly property color violet: mix("#d1aaff", "#6b36a2")
    readonly property color mint: mix("#84eaca", "#116850")
    readonly property color amber: mix("#ffc48b", "#884600")
    readonly property color rose: mix("#ffa6b4", "#9b2d4f")
    readonly property color action: mix("#99e7ff", "#16479e")
    readonly property color actionHover: mix("#c7f3ff", "#274f91")
    readonly property color onAction: mix("#102442", "#ffffff")
}
