import QtQuick

Canvas {
    id: gauge
    property real value: -1            // 0..100, negative = unavailable
    property color accent: Theme.cyan
    property color accent2: Theme.blue
    property real thickness: 9
    property real shown: Math.max(0, value)

    Behavior on shown { NumberAnimation { duration: Theme.ms(560); easing.type: Easing.OutCubic } }
    antialiasing: true
    onShownChanged: requestPaint()
    onAccentChanged: requestPaint()
    onAccent2Changed: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        var cx = width / 2
        var cy = height / 2
        var r = Math.min(width, height) / 2 - thickness / 2 - 1
        var start = Math.PI * 0.75
        var span = Math.PI * 1.5
        ctx.lineWidth = thickness
        ctx.lineCap = "round"
        ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.08)
        ctx.beginPath()
        ctx.arc(cx, cy, r, start, start + span, false)
        ctx.stroke()
        if (shown > 0.5) {
            var grad = ctx.createLinearGradient(0, height, width, 0)
            grad.addColorStop(0, accent2)
            grad.addColorStop(1, accent)
            ctx.strokeStyle = grad
            ctx.beginPath()
            ctx.arc(cx, cy, r, start, start + span * Math.min(shown, 100) / 100, false)
            ctx.stroke()
        }
    }
}
