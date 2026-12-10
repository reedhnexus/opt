import QtQuick

// Small vector icon set drawn on a 24x24 grid so it renders identically on every Windows version.
Canvas {
    id: icon
    property string name: ""
    property color color: Theme.ink
    property real weight: 1.8
    implicitWidth: 20
    implicitHeight: 20
    antialiasing: true

    onColorChanged: requestPaint()
    onNameChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        ctx.scale(width / 24, height / 24)
        ctx.strokeStyle = color
        ctx.fillStyle = color
        ctx.lineWidth = weight
        ctx.lineCap = "round"
        ctx.lineJoin = "round"
        ctx.beginPath()
        var i
        switch (name) {
        case "overview":
            ctx.roundedRect(3.5, 3.5, 7, 7, 2, 2)
            ctx.roundedRect(13.5, 3.5, 7, 7, 2, 2)
            ctx.roundedRect(3.5, 13.5, 7, 7, 2, 2)
            ctx.roundedRect(13.5, 13.5, 7, 7, 2, 2)
            ctx.stroke()
            break
        case "game":
            ctx.moveTo(6, 7); ctx.lineTo(18, 7); ctx.quadraticCurveTo(21, 7, 22, 15)
            ctx.quadraticCurveTo(22.5, 20, 18, 17.5); ctx.lineTo(15, 15.5); ctx.lineTo(9, 15.5)
            ctx.lineTo(6, 17.5); ctx.quadraticCurveTo(1.5, 20, 2, 15); ctx.quadraticCurveTo(3, 7, 6, 7)
            ctx.closePath(); ctx.moveTo(5.5, 11.5); ctx.lineTo(10.5, 11.5)
            ctx.moveTo(8, 9); ctx.lineTo(8, 14); ctx.moveTo(15.5, 13); ctx.lineTo(15.6, 13)
            ctx.moveTo(18.4, 10.4); ctx.lineTo(18.5, 10.4); ctx.stroke(); break
        case "settings":
            ctx.arc(12, 12, 7, 0, Math.PI * 2)
            ctx.stroke()
            ctx.beginPath()
            ctx.arc(12, 12, 2.5, 0, Math.PI * 2)
            ctx.stroke()
            for (i = 0; i < 8; ++i) {
                var angle = i * Math.PI / 4
                ctx.beginPath()
                ctx.moveTo(12 + 7 * Math.cos(angle), 12 + 7 * Math.sin(angle))
                ctx.lineTo(12 + 10 * Math.cos(angle), 12 + 10 * Math.sin(angle))
                ctx.stroke()
            }
            break
        case "power":
            ctx.moveTo(13, 2.5); ctx.lineTo(4.5, 13); ctx.lineTo(11, 13)
            ctx.lineTo(10, 21.5); ctx.lineTo(19.5, 10.5); ctx.lineTo(13, 10.5)
            ctx.closePath()
            ctx.stroke()
            break
        case "tools":
            var knobs = [[6, 8], [12, 16], [18, 10]]
            for (i = 0; i < knobs.length; ++i) {
                ctx.moveTo(3, knobs[i][0]); ctx.lineTo(knobs[i][1] - 3, knobs[i][0])
                ctx.moveTo(knobs[i][1] + 3, knobs[i][0]); ctx.lineTo(21, knobs[i][0])
                ctx.moveTo(knobs[i][1] + 2.6, knobs[i][0])
                ctx.arc(knobs[i][1], knobs[i][0], 2.6, 0, Math.PI * 2, false)
            }
            ctx.stroke()
            break
        case "key":
            ctx.arc(8, 16, 4.2, 0, Math.PI * 2, false)
            ctx.moveTo(11, 13); ctx.lineTo(20, 4)
            ctx.moveTo(16.5, 7.5); ctx.lineTo(19, 10)
            ctx.stroke()
            break
        case "lock":
            ctx.roundedRect(5, 11, 14, 10, 3, 3)
            ctx.moveTo(8, 11); ctx.lineTo(8, 8)
            ctx.arc(12, 8, 4, Math.PI, Math.PI * 2, false)
            ctx.lineTo(16, 11)
            ctx.stroke()
            break
        case "check":
            ctx.moveTo(4.5, 12.5); ctx.lineTo(10, 18); ctx.lineTo(19.5, 6.5)
            ctx.stroke()
            break
        case "shield":
            ctx.moveTo(12, 2.5); ctx.lineTo(20, 5.5); ctx.lineTo(20, 12)
            ctx.bezierCurveTo(20, 17, 16, 20.5, 12, 21.8)
            ctx.bezierCurveTo(8, 20.5, 4, 17, 4, 12)
            ctx.lineTo(4, 5.5)
            ctx.closePath()
            ctx.stroke()
            break
        case "sparkle":
            ctx.moveTo(12, 3)
            ctx.quadraticCurveTo(12.8, 10.2, 21, 12)
            ctx.quadraticCurveTo(12.8, 13.8, 12, 21)
            ctx.quadraticCurveTo(11.2, 13.8, 3, 12)
            ctx.quadraticCurveTo(11.2, 10.2, 12, 3)
            ctx.fill()
            break
        case "cpu":
            ctx.roundedRect(6, 6, 12, 12, 2.5, 2.5)
            ctx.roundedRect(9.5, 9.5, 5, 5, 1, 1)
            for (i = 0; i < 3; ++i) {
                var p = 9 + i * 3
                ctx.moveTo(p, 2.5); ctx.lineTo(p, 6)
                ctx.moveTo(p, 18); ctx.lineTo(p, 21.5)
                ctx.moveTo(2.5, p); ctx.lineTo(6, p)
                ctx.moveTo(18, p); ctx.lineTo(21.5, p)
            }
            ctx.stroke()
            break
        case "memory":
            ctx.roundedRect(2.5, 6.5, 19, 10, 2, 2)
            for (i = 0; i < 3; ++i) {
                ctx.moveTo(7 + i * 5, 10); ctx.lineTo(7 + i * 5, 13)
            }
            for (i = 0; i < 4; ++i) {
                ctx.moveTo(5.5 + i * 4.3, 16.5); ctx.lineTo(5.5 + i * 4.3, 19.5)
            }
            ctx.stroke()
            break
        case "disk":
            ctx.roundedRect(3, 5, 18, 14, 3.5, 3.5)
            ctx.moveTo(3, 14); ctx.lineTo(21, 14)
            ctx.stroke()
            ctx.beginPath()
            ctx.arc(17, 16.6, 1, 0, Math.PI * 2, false)
            ctx.fill()
            break
        case "user":
            ctx.arc(12, 8, 4, 0, Math.PI * 2, false)
            ctx.moveTo(4.5, 21); ctx.quadraticCurveTo(4.5, 14, 12, 14)
            ctx.quadraticCurveTo(19.5, 14, 19.5, 21)
            ctx.stroke()
            break
        case "clock":
            ctx.arc(12, 12, 9, 0, Math.PI * 2, false)
            ctx.moveTo(12, 7); ctx.lineTo(12, 12); ctx.lineTo(15.5, 14)
            ctx.stroke()
            break
        case "logout":
            ctx.moveTo(10, 4); ctx.lineTo(5, 4); ctx.lineTo(5, 20); ctx.lineTo(10, 20)
            ctx.moveTo(9.5, 12); ctx.lineTo(20, 12)
            ctx.moveTo(16, 8); ctx.lineTo(20, 12); ctx.lineTo(16, 16)
            ctx.stroke()
            break
        case "undo":
            ctx.arc(12, 12.5, 7.5, Math.PI * 1.15, Math.PI * 2.55, false)
            ctx.moveTo(5.3, 9.1); ctx.lineTo(5, 4.5)
            ctx.moveTo(5.3, 9.1); ctx.lineTo(9.9, 9)
            ctx.stroke()
            break
        case "refresh":
            ctx.arc(12, 12, 7.5, Math.PI * 0.2, Math.PI * 1.75, false)
            ctx.moveTo(17.8, 3.8); ctx.lineTo(18.4, 8.4); ctx.lineTo(13.8, 8.8)
            ctx.stroke()
            break
        case "external":
            ctx.moveTo(10, 5); ctx.lineTo(6.5, 5)
            ctx.quadraticCurveTo(4.5, 5, 4.5, 7); ctx.lineTo(4.5, 17.5)
            ctx.quadraticCurveTo(4.5, 19.5, 6.5, 19.5); ctx.lineTo(17, 19.5)
            ctx.quadraticCurveTo(19, 19.5, 19, 17.5); ctx.lineTo(19, 14)
            ctx.moveTo(14, 4.5); ctx.lineTo(19.5, 4.5); ctx.lineTo(19.5, 10)
            ctx.moveTo(19.5, 4.5); ctx.lineTo(11, 13)
            ctx.stroke()
            break
        case "copy":
            ctx.roundedRect(9, 9, 11.5, 11.5, 2.5, 2.5)
            ctx.moveTo(15.5, 9); ctx.lineTo(15.5, 6.5)
            ctx.quadraticCurveTo(15.5, 4, 13, 4); ctx.lineTo(6.5, 4)
            ctx.quadraticCurveTo(4, 4, 4, 6.5); ctx.lineTo(4, 13)
            ctx.quadraticCurveTo(4, 15.5, 6.5, 15.5); ctx.lineTo(9, 15.5)
            ctx.stroke()
            break
        case "pulse":
            ctx.moveTo(2.5, 12); ctx.lineTo(7, 12); ctx.lineTo(10, 5)
            ctx.lineTo(14, 19); ctx.lineTo(17, 12); ctx.lineTo(21.5, 12)
            ctx.stroke()
            break
        case "paste":
            ctx.roundedRect(5, 5.5, 14, 15.5, 2.5, 2.5)
            ctx.roundedRect(9, 3, 6, 4.5, 1.5, 1.5)
            ctx.stroke()
            break
        }
    }
}
