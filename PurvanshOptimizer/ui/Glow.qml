import QtQuick
import QtQuick.Shapes

// Soft radial light. Cheap, GPU-friendly alternative to blur effects.
Item {
    id: glow
    property color color: Theme.cyan
    property real strength: 0.3

    Shape {
        anchors.fill: parent
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: glow.width / 2
                centerY: glow.height / 2
                centerRadius: Math.min(glow.width, glow.height) / 2
                focalX: centerX
                focalY: centerY
                GradientStop { position: 0; color: Theme.alpha(glow.color, glow.strength) }
                GradientStop { position: 0.55; color: Theme.alpha(glow.color, glow.strength * 0.32) }
                GradientStop { position: 1; color: Theme.alpha(glow.color, 0) }
            }
            startX: 0; startY: 0
            PathLine { x: glow.width; y: 0 }
            PathLine { x: glow.width; y: glow.height }
            PathLine { x: 0; y: glow.height }
            PathLine { x: 0; y: 0 }
        }
    }
}
