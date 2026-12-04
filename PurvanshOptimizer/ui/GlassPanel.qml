import QtQuick

Rectangle {
    id: panel
    property color edge: "#35496a"
    property color upper: "#25344b"
    property color lower: "#111a2d"
    radius: 21
    border.width: 1
    border.color: edge
    gradient: Gradient {
        GradientStop { position: 0; color: panel.upper }
        GradientStop { position: 1; color: panel.lower }
    }
}
