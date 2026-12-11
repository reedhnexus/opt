import QtQuick

Rectangle {
    id: panel
    property color edge: Theme.stroke
    property color upper: Theme.panelTop

    radius: 20
    border.width: 1
    border.color: panelHover.hovered ? Theme.strokeHi : edge
    color: upper
    gradient: Gradient {
        GradientStop { position: 0; color: Theme.alpha(panel.upper, 0.96) }
        GradientStop { position: 0.58; color: Theme.alpha(panel.upper, 0.60) }
        GradientStop { position: 1; color: Theme.alpha(Theme.bg1, 0.72) }
    }

    HoverHandler { id: panelHover }
    Behavior on border.color { ColorAnimation { duration: Theme.ms(150) } }

    Rectangle {
        x: panel.radius
        y: 1
        width: Math.max(0, parent.width - 2 * x)
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.40; color: Theme.alpha(Theme.reflection, 0.96) }
            GradientStop { position: 1; color: "transparent" }
        }
    }
}
