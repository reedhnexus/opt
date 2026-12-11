pragma Singleton
import QtQuick

QtObject {
    id: theme
    property bool motion: true
    property bool dark: false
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

    readonly property color reflection: mix("#fdfcfb", "#ffffff")
    readonly property color haze: mix("#dcd8d6", "#a39c93")
    readonly property color bg0: mix("#211f20", "#faf9f7")
    readonly property color bg1: mix("#2c2a2b", "#e7e5e1")
    readonly property color panelTop: mix("#363436", "#ffffff")
    readonly property color raised: mix("#414043", "#e5e3df")
    readonly property color stroke: mix("#555255", "#bcb9b4")
    readonly property color strokeHi: mix("#a09d9e", "#817b75")
    readonly property color ink: mix("#fcfbfa", "#252322")
    readonly property color muted: mix("#d8d5d1", "#514d49")
    readonly property color dim: mix("#c1bcb7", "#655f58")
    readonly property color cyan: mix("#f7f5f1", "#574f47")
    readonly property color blue: mix("#e3dfda", "#6f6961")
    readonly property color violet: mix("#cfc7c0", "#74675e")
    readonly property color mint: mix("#a4dfc0", "#315c49")
    readonly property color amber: mix("#ffcf94", "#805020")
    readonly property color rose: mix("#ffb2b8", "#963d49")
    readonly property color action: mix("#f5f2ee", "#302b27")
    readonly property color actionHover: mix("#ffffff", "#514940")
    readonly property color actionText: mix("#292626", "#ffffff")
}
