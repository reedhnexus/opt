import QtQuick

Canvas {
    id: spark
    property var points: []            // values 0..100, newest last
    property color accent: Theme.cyan
    property int capacity: 40
    antialiasing: true

    onPointsChanged: requestPaint()
    onAccentChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        var n = points.length
        var w = width
        var h = height
        var pad = 3
        // faint baseline so an empty chart still reads as a chart
        ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.07)
        ctx.lineWidth = 1
        ctx.beginPath()
        ctx.moveTo(0, h - 0.5)
        ctx.lineTo(w, h - 0.5)
        ctx.stroke()
        if (n < 2)
            return
        var step = w / (capacity - 1)
        var xs = []
        var ys = []
        for (var i = 0; i < n; ++i) {
            xs.push(w - (n - 1 - i) * step)
            ys.push(pad + (h - pad * 2) * (1 - Math.max(0, Math.min(100, points[i])) / 100))
        }
        var path = function () {
            ctx.moveTo(xs[0], ys[0])
            for (var j = 1; j < n; ++j) {
                var mx = (xs[j - 1] + xs[j]) / 2
                var my = (ys[j - 1] + ys[j]) / 2
                ctx.quadraticCurveTo(xs[j - 1], ys[j - 1], mx, my)
            }
            ctx.lineTo(xs[n - 1], ys[n - 1])
        }
        var fill = ctx.createLinearGradient(0, 0, 0, h)
        fill.addColorStop(0, Qt.rgba(accent.r, accent.g, accent.b, 0.32))
        fill.addColorStop(1, Qt.rgba(accent.r, accent.g, accent.b, 0))
        ctx.beginPath()
        path()
        ctx.lineTo(xs[n - 1], h)
        ctx.lineTo(xs[0], h)
        ctx.closePath()
        ctx.fillStyle = fill
        ctx.fill()
        ctx.beginPath()
        path()
        ctx.strokeStyle = accent
        ctx.lineWidth = 2
        ctx.lineJoin = "round"
        ctx.lineCap = "round"
        ctx.stroke()
    }
}
