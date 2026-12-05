import QtQuick

Rectangle {
    id: panel
    property color edge: Theme.stroke
    property color upper: Theme.panelTop
    property color lower: Theme.panelBottom
    property bool sheen: true

    radius: 20
    border.width: 1
    border.color: edge
    gradient: Gradient {
        GradientStop { position: 0; color: panel.upper }
        GradientStop { position: 1; color: panel.lower }
    }

    // Thin highlight along the top edge for a glass lip.
    Rectangle {
        visible: panel.sheen
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 1
        anchors.leftMargin: panel.radius * 0.7
        anchors.rightMargin: panel.radius * 0.7
        height: 1
        color: Qt.rgba(1, 1, 1, 0.11)
    }
}
