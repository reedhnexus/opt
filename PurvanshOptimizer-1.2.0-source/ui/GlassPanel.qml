import QtQuick

Rectangle {
    property color edge: Theme.stroke
    property color upper: Theme.panelTop

    radius: 12
    border.width: 1
    border.color: edge
    color: upper
}
